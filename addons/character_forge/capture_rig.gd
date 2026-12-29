extends Node3D
## A private copy. Its parent transform carries the tile's view rotation.
const Actor = preload("actor.gd")
var model: Node3D
var kind: String
var player: AnimationPlayer
var rig: Skeleton3D
var upper_root: Node3D
var socket: Node3D
var socket_name := ""
var socket_joint := -1
var socket_offset := Vector3.ZERO
var waist_joint := -1
var meshes: Array[MeshInstance3D] = []
var joints := {}
var boxes := {}


func build(family: String, values: Dictionary) -> void:
	kind = family
	match kind:
		"character":
			var avatar := Actor.Human.new()
			avatar.set_params(Actor.Catalog.Human.parse(values))
			add_child(avatar)
			model = avatar.export_copy()
			avatar.free()
		"mech": model = Actor.Robot.new()
		"creature": model = Actor.Beast.new()
		"alien": model = Actor.Visitor.new()
	add_child(model)
	model.set_process(false)
	match kind:
		"character":
			player = model.get_node("AnimationPlayer")
			player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			upper_root = model.get_node("Rig/Hips/Chest")
			socket = upper_root.get_node("ArmL/ArmRest/UpperArm/Forearm/Hand")
			socket_name = "right_hand"
		"alien":
			model.build(values)
			upper_root = model.trunk
			socket = model.head
			socket_name = "cranium"
		"creature":
			model.rebuild(values)
			socket = model.head_joint
			socket_name = "head"
		"mech":
			model.rebuild(values)
			rig = model.skeleton
			waist_joint = rig.find_bone("Chest")
			socket_joint = rig.find_bone("HandL")
			socket_name = "weapon_wrist"
	for item: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not item.mesh or not item.is_visible_in_tree():
			continue
		meshes.append(item)
		if rig:
			# The mech kit stores rigid geometry in bind space.
			var bind: int = item.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES][0]
			var joint := rig.find_bone(item.skin.get_bind_name(bind))
			joints[item] = joint
			var box := item.skin.get_bind_pose(bind) * item.get_aabb()
			boxes[joint] = boxes[joint].merge(box) if boxes.has(joint) else box
			if String(item.name).to_lower().begins_with("muzzle bore"):
				socket_name = "muzzle"
				socket_joint = joint
				socket_offset = box.get_center()


func sample(clip: String, seconds: float) -> void:
	match kind:
		"character":
			if player.current_animation != clip:
				player.play(clip, 0.0)
			player.seek(seconds, true)
		"alien": model.pose(clip,seconds)
		_: model.sample_export_pose(clip,seconds)


func bounds() -> AABB:
	# Only called on the unrotated probe, before the tiles are positioned.
	var result := AABB()
	if rig:
		for joint in boxes:
			result = result.merge((rig.global_transform * rig.get_bone_global_pose(joint)) * boxes[joint])
	else:
		for item in meshes:
			var box := item.custom_aabb if item.custom_aabb.size.length_squared() > 0 else item.get_aabb()
			result = result.merge(item.global_transform * box)
	return result


func upper(item: MeshInstance3D) -> bool:
	if rig:
		var joint: int = joints[item]
		while joint >= 0:
			if joint == waist_joint:
				return true
			joint = rig.get_bone_parent(joint)
		return false
	return upper_root != null and upper_root.is_ancestor_of(item)


func anchors(scale_px: float, anchor: Vector2i) -> Array:
	var point := global_position
	var waist := point
	if rig:
		point = rig.global_transform * (rig.get_bone_global_pose(socket_joint) * socket_offset)
		waist = rig.global_transform * rig.get_bone_global_pose(waist_joint).origin
	else:
		if socket:
			point = socket.global_position
		if upper_root:
			waist = upper_root.global_position
	return [_pixel(point, scale_px, anchor), _pixel(waist, scale_px, anchor)]


func _pixel(point: Vector3, scale_px: float, anchor: Vector2i) -> Array:
	var delta := (point - global_position) * scale_px
	return [snappedf(anchor.x + delta.x,0.01), snappedf(anchor.y - delta.y,0.01)]
