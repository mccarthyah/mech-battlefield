extends Node3D
## Crowd LOD. Merge the alien's rigid parts once per sampled pose, then
## submit the entire swarm with one instanced draw at each animation step.
const Forge = preload("api.gd")
var camera := Camera3D.new()
var poses: Array[ArrayMesh] = []
var instances := MultiMesh.new()
var pilot: Forge.Actor
var walking := false
var torso_yaw := 0.0


func build(player: Dictionary, enemy: Dictionary, pitch: float) -> void:
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0,sin(pitch),cos(pitch))*42
	camera.rotation.x = -pitch
	camera.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101d29")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cadfff")
	env.ambient_light_energy = 0.62
	camera.environment = env
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at(Vector3(4,-6,-5),Vector3.UP)
	sun.light_energy = 1.35
	pilot = Forge.spawn(self,player)
	pilot.model.get_node("AnimationPlayer").mixer_applied.connect(_aim)
	var enemy_rig := Forge.Actor.Visitor.new()
	add_child(enemy_rig)
	enemy_rig.build(Forge.Actor.resolve(enemy),true)
	for f in 14:
		enemy_rig.pose("Travel",1.2*f/14)
		poses.append(_merge(enemy_rig))
	enemy_rig.free()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = poses[0]
	var crowd := MultiMeshInstance3D.new()
	crowd.multimesh = instances
	add_child(crowd)


func _merge(actor: Node3D) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for part: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		var arrays := part.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var color: Color = part.get_active_material(0).albedo_color
		var xform := part.global_transform
		tool.set_color(color)
		for j in vertices.size():
			tool.set_normal((xform.basis * normals[j]).normalized())
			tool.add_vertex(xform * vertices[j])
		for index in arrays[Mesh.ARRAY_INDEX]:
			tool.add_index(base + index)
		base += vertices.size()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	tool.set_material(mat)
	return tool.commit()


func update_view(game: RefCounted, height: float, moving: bool) -> void:
	camera.size = height
	if moving != walking:
		walking = moving
		pilot.play("move" if moving else "idle")
	pilot.rotation.y = atan2(game.facing.x,game.facing.y)
	torso_yaw = atan2(game.aim.x,game.aim.y) - pilot.rotation.y
	_aim()
	if instances.instance_count != game.units.size():
		instances.instance_count = game.units.size()
	instances.mesh = poses[floori(game.time * poses.size() / 1.2) % poses.size()]
	for i in game.units.size():
		var offset: Vector2 = game.units[i] - game.pilot
		var rot := Basis(Vector3.UP,atan2(-offset.x,-offset.y))
		instances.set_instance_transform(i,Transform3D(rot,Vector3(offset.x,0,offset.y)))


func _aim() -> void:
	var chest: Node3D = pilot.model.get_node("Rig/Hips/Chest")
	chest.rotation.y = torso_yaw


func hand_position() -> Vector2:
	var hand: Node3D = pilot.model.get_node("Rig/Hips/Chest/ArmL/ArmRest/UpperArm/Forearm/Hand")
	return camera.unproject_position(hand.global_position)
