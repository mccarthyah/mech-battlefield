extends RefCounted

const Chassis = preload("res://addons/character_forge/runtime/scripts/mech/mech_chassis.gd")
const Forge = preload("res://addons/character_forge/api.gd")

# Advance from ground distance after collision resolution. A planted foot
# travels backward exactly as far as the body advances during stance.
static func update(actor: Forge.Actor, travel: Vector3, dt: float) -> bool:
	travel.y = 0
	var distance := travel.length()
	var walking := distance > 0.0001
	var alien: bool = actor.recipe.kind == "alien"
	if walking != actor.has_meta("stride_phase"):
		if alien:
			actor.set_process(not walking)
		actor.play("move" if walking else "idle")
		if not walking:
			actor.remove_meta("stride_phase")
		elif not alien:
			actor.model.player.pause()
	if not walking:
		return false

	var speed := distance / dt
	var stride := 0.84 + speed * 0.30
	# Shorter contact time at running speeds keeps the stride within leg reach.
	var stroke := minf(stride * 0.54, 0.72 if alien else 0.63)
	var stance := stroke / stride
	var phase := fposmod(float(actor.get_meta("stride_phase", stance * 0.5)) + distance / stride, 1.0)
	actor.set_meta("stride_phase", phase)
	var local := actor.model.global_basis.inverse()
	var steps: Array[Vector3] = []
	for side in 2:
		var t := fposmod(phase + side * 0.5, 1.0)
		var along := stroke * 0.5 - t * stride
		var lift := 0.0
		if t > stance:
			var swing := (t - stance) / (1.0 - stance)
			along = stroke * (smoothstep(0,1,swing) - 0.5)
			lift = sin(PI * swing) * minf(0.25,0.13 + speed * 0.022)
		steps.append(local * (travel.normalized() * along + Vector3.UP * lift))
	if alien:
		actor.model.pose("Travel", phase * actor.model.CLIPS.Travel, steps)
	else:
		pose_mech(actor, phase, steps)
	return true

static func pose_mech(actor: Forge.Actor, phase: float, steps: Array[Vector3]):
	var model = actor.model
	var rig: Skeleton3D = model.skeleton
	model.player.seek(phase * model.player.current_animation_length, true)
	var root := rig.find_bone("Root")
	var shift := rig.get_bone_pose_position(root)
	# Bend the knees enough for the longer step, retaining the clip's weight shift.
	shift.y -= 0.22
	rig.set_bone_pose_position(root, shift)
	for leg in model.walk_legs:
		var offset: Vector3 = steps[roundi(leg.phase * 2)] - shift - Vector3.UP * model.walk_drop
		var rotations := Chassis.solve_leg(leg, offset, actor.appearance.chassis)
		for i in 3:
			rig.set_bone_pose_rotation(rig.find_bone(leg.bones[i]), rotations[i])
