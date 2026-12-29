extends Node3D
## Run this scene with F6. The four example actors share one coordinate system.
const Forge = preload("api.gd")
const SLOTS := [Vector3(-0.94,0,0.18),Vector3(-2.86,0,0),Vector3(0.72,0,0.08),Vector3(2.89,0,-0.14)]


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("243344")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e6f4ff")
	env.ambient_light_energy = 0.43
	world.environment = env
	add_child(world)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = CylinderMesh.new()
	floor_mesh.scale = Vector3(10.7,0.08,6.1)
	floor_mesh.position.y = -0.08
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("233345")
	mat.roughness = 0.85
	floor_mesh.material_override = mat
	add_child(floor_mesh)
	for pos: Vector3 in [Vector3(-4,6,4),Vector3(4,2,2),Vector3(1,4,-4)]:
		var light := DirectionalLight3D.new()
		light.light_color = Color("ffeaca") if pos.x < 0 else Color("a4dfff")
		light.light_energy = 0.96 if pos.x < 0 or pos.z < 0 else 0.43
		light.shadow_enabled = pos.x < 0
		add_child(light)
		light.position = pos
		light.look_at(Vector3.ZERO)
	var camera := Camera3D.new()
	add_child(camera)
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 49
	camera.position = Vector3(0,2.62,10)
	camera.look_at(Vector3(0,0.98,0))
	var roster: Array = JSON.parse_string(FileAccess.get_file_as_string("res://addons/character_forge/roster.json"))
	for i in mini(roster.size(),SLOTS.size()):
		var actor := Forge.spawn(self,roster[i],SLOTS[i])
		if actor:
			actor.rotation.y = [0.24,0.34,-0.46,-0.4][i]

