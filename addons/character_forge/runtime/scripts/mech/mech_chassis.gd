extends RefCounted
## Dimensions in the industrial kit's rest space. The custom chains share the
## pelvis, skin and animation library with the upper body.
const Kit := preload("res://addons/character_forge/runtime/scripts/mech/mech_equipment.gd")
enum Type { STANDARD, RAPTOR, QUAD, HEX, TRACKS }
const HIP_HEIGHT := 2.15
const PATH := "world/Skeleton3D:"
const WALK_SAMPLES := 48

var rig: Skeleton3D
var kit: Kit
var style: int
var legs: Array[Dictionary] = []
var drop := 0.0


func build(skeleton: Skeleton3D, equipment: Kit, items: Array, p: Dictionary) -> void:
	rig = skeleton
	kit = equipment
	style = int(p.get("chassis", 0))
	# Each transforming rig extends its own skin with folding hardware.
	var skin := kit.panel.skin.duplicate() as Skin
	for item: MeshInstance3D in items:
		item.skin = skin
	if style == Type.STANDARD:
		for side in ["L", "R"]:
			var chain := ["Hip" + side, "Knee" + side, "Foot" + side]
			var joints: Array[Vector3] = []
			for bone in chain:
				joints.append(rig.get_bone_global_rest(rig.find_bone(bone)).origin)
			legs.append({"bones": chain, "joints": joints, "phase": 0.0 if side == "L" else 0.5})
		return

	for item: MeshInstance3D in items:
		var bind: int = item.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES][0]
		var bone := String(item.skin.get_bind_name(bind))
		if bone.begins_with("Hip") or bone.begins_with("Knee") or bone.begins_with("Foot"):
			item.visible = false
	if style == Type.TRACKS:
		_tracks()
		return
	var pairs := 1 if style == Type.RAPTOR else (2 if style == Type.QUAD else 3)
	drop = [0.0, 0.0, 0.22, 0.36][style]
	if pairs > 1:
		kit.piece("Undercarriage", "Pelvis", "dark", Vector3(0, 2.06, 0), Vector3(1.47, 0.55, pairs * 0.83))
		kit.piece("Keel", "Pelvis", "blue", Vector3(0, 2.08, 0), Vector3(1.2, 0.37, pairs * 0.9))
	for row in pairs:
		for side in [-1, 1]:
			var offset := (row - (pairs - 1) * 0.5)
			var hip := Vector3(side * 0.62, HIP_HEIGHT, offset * 0.99)
			var knee := Vector3(side * 0.94, 1.31, -0.78)
			var foot := Vector3(side * 1.02, 0.28, 0.25)
			if pairs > 1:
				var spread := offset * (2.35 if pairs == 2 else 1.55)
				hip.y = 2.02
				knee = Vector3(side * 1.32, 1.87, spread)
				foot = Vector3(side * (2.38 if offset == 0 else 1.91), 0.19 + drop, spread * 1.23)
			var phase := 0.5 * ((row + int(side > 0)) % 2)
			_add_leg(hip, knee, foot, phase, p)


func _bone(title: String, parent: String, point: Vector3) -> void:
	var index := rig.add_bone(title)
	var parent_index := rig.find_bone(parent)
	rig.set_bone_parent(index, parent_index)
	var local := point - rig.get_bone_global_rest(parent_index).origin
	rig.set_bone_rest(index, Transform3D(Basis.IDENTITY, local))
	rig.reset_bone_pose(index)
	kit.panel.skin.add_named_bind(title, Transform3D(Basis.IDENTITY, -point))


func _add_leg(hip: Vector3, knee: Vector3, foot: Vector3, phase: float, p: Dictionary) -> void:
	var suffix := str(legs.size())
	var a := "Strut" + suffix
	var b := "Piston" + suffix
	var c := "Pad" + suffix
	_bone(a, "Pelvis", hip)
	_bone(b, a, knee)
	_bone(c, b, foot)
	legs.append({"bones": [a, b, c], "joints": [hip, knee, foot], "phase": phase})
	var raptor := style == Type.RAPTOR
	var width := (0.57 if raptor else 0.39) * float(p.get("armor_scale", 1))
	kit.beam("Upper link", a, "dark", hip, knee, width * 0.82)
	kit.beam("Thigh shell", a, "white" if raptor else "blue", hip.lerp(knee, 0.13), hip.lerp(knee, 0.82), width * 1.12)
	kit.piece("Hinge", b, "black", knee, Vector3.ONE * width * 1.14)
	if int(p.get("knee_plates", 1)):
		kit.piece("Hinge guard", b, "yellow", knee + Vector3.BACK * width * 0.38, Vector3(1.18, 0.99, 0.58) * width)
	kit.beam("Ram", b, "steel", knee, foot, width * 0.54)
	kit.beam("Shin guard", b, "blue", knee.lerp(foot, 0.16), knee.lerp(foot, 0.71), width)
	kit.beam("Shin band", b, "yellow", knee.lerp(foot, 0.61), knee.lerp(foot, 0.69), width * 1.05)
	if raptor:
		kit.piece("Heel", c, "dark", foot, Vector3(0.72, 0.56, 0.64))
		for toe in [-1, 1]:
			kit.piece("Talon", c, "steel", foot + Vector3(toe * 0.23, -0.12, 0.4), Vector3(0.32, 0.32, 1.05))
			kit.piece("Toe cap", c, "blue", foot + Vector3(toe * 0.23, 0.04, 0.36), Vector3(0.37, 0.23, 0.6))
	else:
		kit.piece("Ground pad", c, "black", foot - Vector3.UP * 0.08, Vector3(0.59, 0.22, 0.78))
		kit.piece("Ankle guard", c, "blue", foot + Vector3.UP * 0.1, Vector3(0.51, 0.31, 0.63))


func _tracks() -> void:
	drop = 0.69
	_bone("Bogies", "Pelvis", Vector3(0, drop + 0.55, 0))
	kit.piece("Hull", "Bogies", "dark", Vector3(0, drop + 0.96, 0), Vector3(2.32, 0.78, 2.3))
	kit.piece("Glacis", "Bogies", "blue", Vector3(0, drop + 1.05, 0.72), Vector3(1.78, 0.61, 1.15))
	for j in 4:
		_bone("Wheel" + str(j), "Bogies", Vector3(0, drop + 0.51, (j - 1.5) * 0.74))
	for side in [-1, 1]:
		var center := Vector3(1.19 * side, 0.55 + drop, 0)
		kit.piece("Track", "Bogies", "black", center, Vector3(0.89, 1.1, 3.12))
		kit.piece("Fender", "Bogies", "blue", center + Vector3.UP * 0.56, Vector3(0.98, 0.28, 3.18))
		kit.piece("Marker", "Bogies", "glow", center + Vector3(0, 0.57, 1.6), Vector3(0.49, 0.12, 0.07))
		for j in 4:
			var hub := center + Vector3(side * 0.45, -0.04, (j - 1.5) * 0.74)
			var wheel := "Wheel" + str(j)
			kit.hub(wheel, "dark", hub, Vector3(0.16, 0.67, 0.67))
			kit.hub(wheel, "steel", hub + Vector3.RIGHT * side * 0.09, Vector3(0.12, 0.37, 0.37))
			kit.piece("Drive bar", wheel, "gold", hub + Vector3.RIGHT * side * 0.16, Vector3(0.06, 0.11, 0.45))
		for j in 5:
			kit.piece("Cleat", "Bogies", "dark", center + Vector3(0, j * 0.19 - 0.42, 1.57), Vector3(0.8, 0.095, 0.08))

## Bake keys into the same clips used by the preview, sprite baker and GLB.
func animate(anim: Animation, walking: bool, jumping: bool) -> void:
	var path := NodePath(PATH + "Root")
	var root_track := anim.find_track(path, Animation.TYPE_POSITION_3D)
	var original := anim.duplicate() as Animation
	var tracks := {}
	for leg in legs:
		for bone in leg.bones:
			tracks[bone] = _track(anim, bone, Animation.TYPE_ROTATION_3D)
	if style == Type.TRACKS:
		tracks.Bogies = _track(anim, "Bogies", Animation.TYPE_POSITION_3D)
		for j in 4:
			var wheel := _track(anim, "Wheel" + str(j), Animation.TYPE_ROTATION_3D)
			for k in 13:
				var angle := TAU * k / 12.0 if walking else 0.0
				anim.rotation_track_insert_key(wheel, anim.length * k / 12.0, Quaternion(Vector3.RIGHT, angle))
	if style >= Type.QUAD:
		_guard(anim)
	var samples := WALK_SAMPLES if walking else roundi(anim.length * 40)
	var body := _track(anim, "Root", Animation.TYPE_POSITION_3D)
	for i in samples + 1:
		var phase := float(i) / samples
		var time := phase * anim.length
		var shift := original.position_track_interpolate(root_track, time)
		if walking:
			# Each half-cycle begins at contact. Compress quickly, recover
			# slowly and transfer weight to the planted side before lift.
			var beat := fmod(phase * 2.0, 1.0)
			var impact := smoothstep(0, 0.12, beat) * (1.0 - smoothstep(0.12, 0.74, beat))
			var sway := -sin(phase * TAU) * (0.115 if legs.size() == 2 else 0.045)
			shift = Vector3(sway, -0.066 - 0.145 * impact, 0)
			if style == Type.TRACKS:
				shift = Vector3(0, -0.03 + 0.025 * cos(phase * TAU * 4), 0)
		shift.y -= drop
		anim.position_track_insert_key(body, time, shift)
		var air := maxf(0.0, shift.y + drop) if jumping else 0.0
		var compensation := Vector3.UP * (air - drop) - shift
		if style == Type.TRACKS:
			var rest := rig.get_bone_rest(rig.find_bone("Bogies")).origin
			anim.position_track_insert_key(tracks.Bogies, time, rest + compensation)
		for leg in legs:
			var offset := compensation
			if walking:
				offset += _step(fposmod(phase + leg.phase, 1.0))
			_pose_leg(anim, tracks, leg, time, offset)


## Short bases need a forward guard pose to clear the front suspension.
## Blend back to the authored arm as it extends for a punch or shot.
func _guard(anim: Animation) -> void:
	for side in ["L", "R"]:
		var shoulder := anim.find_track(NodePath(PATH + "Shoulder" + side), Animation.TYPE_ROTATION_3D)
		var elbow := anim.find_track(NodePath(PATH + "Elbow" + side), Animation.TYPE_ROTATION_3D)
		for track in [elbow, shoulder]:
			for key in anim.track_get_key_count(track):
				var time := anim.track_get_key_time(track, key)
				var raised := anim.rotation_track_interpolate(shoulder, time) * Vector3.DOWN
				var weight := 1.0 - smoothstep(0.36, 0.94, raised.z)
				var angle := -0.97 if track == shoulder else -0.58
				var q: Quaternion = anim.track_get_key_value(track, key)
				var guard := Quaternion(Vector3.RIGHT, angle) * q.slerp(Quaternion.IDENTITY, 0.7)
				anim.track_set_key_value(track, key, q.slerp(guard, weight))


## Shoot timeline, in seconds: raise, shot, sweep, shot, reload, shot, lower.
## Poses are Euler angles for Chest, Head, ShoulderL and ElbowL. Values
## follow the baked Shoot pose (aim: shoulder -1.26, elbow -0.21).
const SHOOT_LENGTH := 6.0
const SHOOT_FPS := 25
const SHOOT_POSES := {
	"rest": {"Chest": Vector3.ZERO, "Head": Vector3.ZERO, "ShoulderL": Vector3.ZERO, "ElbowL": Vector3.ZERO},
	"aim": {"Chest": Vector3(0, 0.14, 0), "Head": Vector3(0, -0.14, 0), "ShoulderL": Vector3(-1.26, 0.58, -0.6), "ElbowL": Vector3(-0.21, 0, 0)},
	"kick": {"Chest": Vector3(-0.07, 0.14, 0), "Head": Vector3(0, -0.14, 0), "ShoulderL": Vector3(-1.17, 0.43, -0.47), "ElbowL": Vector3(-0.35, 0, 0)},
	"left": {"Chest": Vector3(0, 0.45, 0), "Head": Vector3(0, -0.3, 0), "ShoulderL": Vector3(-1.26, 0.58, -0.6), "ElbowL": Vector3(-0.21, 0, 0)},
	"right": {"Chest": Vector3(0, -0.35, 0), "Head": Vector3(0, 0.25, 0), "ShoulderL": Vector3(-1.26, 0.58, -0.6), "ElbowL": Vector3(-0.21, 0, 0)},
	"reload": {"Chest": Vector3(0.1, 0, 0), "Head": Vector3(0.15, 0, 0), "ShoulderL": Vector3(-0.45, 0.35, -0.25), "ElbowL": Vector3(-1.5, 0, 0)},
	"half": {"Chest": Vector3(0, 0.07, 0), "Head": Vector3(0, -0.05, 0), "ShoulderL": Vector3(-0.7, 0.3, -0.3), "ElbowL": Vector3(-0.8, 0, 0)},
}
const SHOOT_KEYS := [
	[0.0, "rest"], [0.7, "aim"], [1.0, "kick"], [1.25, "aim"],
	[1.6, "left"], [2.2, "right"], [2.6, "aim"],
	[2.9, "kick"], [3.15, "aim"],
	[3.5, "reload"], [4.3, "reload"], [4.8, "aim"],
	[5.0, "kick"], [5.25, "aim"], [5.6, "half"], [6.0, "rest"],
]


## Rebuilds a Shoot clip on an idle base. Only the weapon arm, torso and head
## are keyed; legs and body keep the idle motion, so the sequence is not a loop.
func stage_shoot(anim: Animation) -> void:
	var bones := ["Chest", "Head", "ShoulderL", "ElbowL"]
	var tracks := {}
	for bone in bones:
		tracks[bone] = _track(anim, bone, Animation.TYPE_ROTATION_3D)
	var samples := roundi(SHOOT_LENGTH * SHOOT_FPS)
	for i in samples + 1:
		var time := SHOOT_LENGTH * i / samples
		var from: Array = SHOOT_KEYS[0]
		var to: Array = SHOOT_KEYS[SHOOT_KEYS.size() - 1]
		for k in range(SHOOT_KEYS.size() - 1):
			if time >= SHOOT_KEYS[k][0] and time <= SHOOT_KEYS[k + 1][0]:
				from = SHOOT_KEYS[k]
				to = SHOOT_KEYS[k + 1]
				break
		var span: float = float(to[0]) - float(from[0])
		var w := 0.0 if span <= 0.0 else smoothstep(0.0, 1.0, (time - float(from[0])) / span)
		for bone in bones:
			var a: Vector3 = SHOOT_POSES[from[1]][bone]
			var b: Vector3 = SHOOT_POSES[to[1]][bone]
			anim.rotation_track_insert_key(tracks[bone], time, Quaternion.from_euler(a.lerp(b, w)))
	if style >= Type.QUAD:
		_guard(anim)


## Give hanging arms a relaxed bend. Keep each free hand rigidly aligned
## with its cuff, including during the raise, sweep and reload.
func pose_free_arm(anim: Animation, side: String) -> void:
	if style >= Type.QUAD:
		return
	var shoulder := anim.find_track(NodePath(PATH + "Shoulder" + side), Animation.TYPE_ROTATION_3D)
	var elbow := anim.find_track(NodePath(PATH + "Elbow" + side), Animation.TYPE_ROTATION_3D)
	for key in anim.track_get_key_count(elbow):
		var time := anim.track_get_key_time(elbow, key)
		var upper := anim.rotation_track_interpolate(shoulder, time)
		var q: Quaternion = anim.track_get_key_value(elbow, key)
		var lift := (upper * q * Vector3.DOWN).z
		var bend := 0.38 * (1.0 - smoothstep(0.1, 0.85, lift))
		anim.track_set_key_value(elbow, key, q * Quaternion(Vector3.RIGHT, -bend))


func aim(anim: Animation) -> void:
	# Cancel the entire chain's lateral rotation, including torso twist
	# in Walk and Shoot. Only pitch down while the weapon is lowered.
	if style < Type.QUAD:
		# Keep a slight elbow bend so the cuff and barrel form one line.
		var elbow := anim.find_track(NodePath(PATH + "ElbowL"), Animation.TYPE_ROTATION_3D)
		for key in anim.track_get_key_count(elbow):
			var time := anim.track_get_key_time(elbow, key)
			var shoulder := anim.find_track(NodePath(PATH + "ShoulderL"), Animation.TYPE_ROTATION_3D)
			var upper := anim.rotation_track_interpolate(shoulder, time)
			var q: Quaternion = anim.track_get_key_value(elbow, key)
			var angle := atan2((upper * q * Vector3.DOWN).z, -(upper * q * Vector3.DOWN).y)
			if angle < 0.38:
				anim.track_set_key_value(elbow, key, q * Quaternion(Vector3.RIGHT, angle - 0.38))
	var wrist := _track(anim, "HandL", Animation.TYPE_ROTATION_3D)
	var chain: Array[int] = []
	for bone in ["Chest", "ShoulderL", "ElbowL"]:
		chain.append(anim.find_track(NodePath(PATH + bone), Animation.TYPE_ROTATION_3D))
	var samples := roundi(anim.length * 80)
	# Include the original recoil keys, which can fall between ticks.
	var times := {}
	for i in samples + 1:
		times[anim.length * i / samples] = true
	for track in chain:
		for key in anim.track_get_key_count(track):
			times[anim.track_get_key_time(track, key)] = true
	var ordered := times.keys()
	ordered.sort()
	for time: float in ordered:
		var parent := Quaternion.IDENTITY
		for track in chain:
			parent *= anim.rotation_track_interpolate(track, time)
		var raised := (parent * Vector3.DOWN).z
		var pitch := acos(clampf(raised, 0.38, 1.0)) * (1.0 - smoothstep(0.82, 0.97, raised))
		anim.rotation_track_insert_key(wrist, time, parent.inverse() * Quaternion(Vector3.RIGHT, pitch))


func _track(anim: Animation, name: String, kind: Animation.TrackType) -> int:
	var path := NodePath(PATH + name)
	var index := anim.find_track(path, kind)
	if index >= 0:
		for key in range(anim.track_get_key_count(index) - 1, -1, -1):
			anim.track_remove_key(index, key)
	else:
		index = anim.add_track(kind)
		anim.track_set_path(index, path)
	return index


func _step(phase: float) -> Vector3:
	# A long planted stroke, then lift, swing forward and slam down.
	var reach := 0.41 if legs.size() == 2 else 0.32
	if phase < 0.58:
		return Vector3(0, 0, lerpf(reach, -reach, phase / 0.58))
	var swing := (phase - 0.58) / 0.42
	var lift := 0.59 if legs.size() == 2 else 0.42
	var height := smoothstep(0, 0.56, swing) * (1.0 - smoothstep(0.72, 1, swing))
	return Vector3(0, lift * height, lerpf(-reach, reach, smoothstep(0.08, 0.88, swing)))


## Solve a two-link chain in the plane of its bend, then counter-rotate
## the ankle. A rear-facing pole gives the raptor its inverted knee.
func _pose_leg(anim: Animation, tracks: Dictionary, leg: Dictionary, time: float, offset: Vector3) -> void:
	var rotations := solve_leg(leg, offset, style)
	for i in 3:
		anim.rotation_track_insert_key(tracks[leg.bones[i]], time, rotations[i])


static func solve_leg(leg: Dictionary, offset: Vector3, style_id: int) -> Array[Quaternion]:
	var hip: Vector3 = leg.joints[0]
	var knee: Vector3 = leg.joints[1]
	var foot: Vector3 = leg.joints[2]
	var upper := knee - hip
	var lower := foot - knee
	var target := foot + offset - hip
	var axis := target.normalized()
	var distance := clampf(target.length(), absf(upper.length() - lower.length()) + 0.0001, upper.length() + lower.length())
	var along := (upper.length_squared() - lower.length_squared() + distance * distance) / (2 * distance)
	var pole := Vector3.BACK
	if style_id == Type.RAPTOR:
		pole = Vector3.FORWARD
	elif style_id in [Type.QUAD, Type.HEX]:
		pole = knee - hip
	var bend := pole.slide(axis).normalized()
	var joint := along * axis + bend * sqrt(maxf(0, upper.length_squared() - along * along))
	var thigh := Quaternion(upper.normalized(), joint.normalized())
	var shin := Quaternion(lower.normalized(), (axis * distance - joint).normalized())
	return [thigh, thigh.inverse() * shin, shin.inverse()]
