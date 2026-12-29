extends Node3D

const SAND = preload("res://sand.gdshader")
const CAMERA_MASK := 2
var rng := RandomNumberGenerator.new()

func block(pos: Vector3, size: Vector3, paint: String, sides := 0, lit := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	if sides:
		var rock := CylinderMesh.new()
		rock.radial_segments = sides
		rock.rings = 0
		rock.top_radius = 0.41
		rock.bottom_radius = 0.5
		rock.height = 1
		part.mesh = rock
	else:
		part.mesh = BoxMesh.new()
	part.scale = size
	part.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(paint)
	if lit:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	part.material_override = mat
	add_child(part)
	return part

func solid(pos: Vector3, size: Vector3):
	var body := StaticBody3D.new()
	body.collision_layer |= CAMERA_MASK
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = size
	body.position = pos
	body.add_child(col)
	add_child(body)

func _ready():
	rng.seed = 709
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("145584")
	sky.sky_horizon_color = Color("ffdecb")
	sky.sky_curve = 0.14
	sky.ground_horizon_color = sky.sky_horizon_color
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d4e8ff")
	env.ambient_light_energy = 0.47
	env.fog_enabled = true
	env.fog_light_color = Color("ffdbba")
	env.fog_density = 0.0048
	env.fog_sky_affect = 0.12
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -48, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65
	sun.light_color = Color("ffe4c3")
	sun.light_energy = 0.96
	add_child(sun)

	var floor_size := Vector3(400,1,400)
	var floor_pos := Vector3.DOWN*0.5
	var terrain := block(floor_pos,floor_size,"ffffff")
	var sand := ShaderMaterial.new()
	sand.shader = SAND
	terrain.material_override = sand
	solid(floor_pos,floor_size)
	for i in 85:
		var dir := Vector3.FORWARD.rotated(Vector3.UP,i*2.4)
		var p := dir*rng.randf_range(78,155)
		var w := rng.randf_range(14,43)
		var h := rng.randf_range(6,26)
		for j in 3:
			var layer := block(p+Vector3.UP*h*(0.15+0.31*j), Vector3(w,h*0.36,w),["844942","a55942","c77750"][j],7)
			layer.rotation.y = i
			w *= 0.82
	for i in 330:
		var p := Vector3.FORWARD.rotated(Vector3.UP,i*2.4)*rng.randf_range(6,76)
		var w := rng.randf_range(0.08,0.62)
		block(p,Vector3(w,w*0.54,w*1.5),"955c49",5).rotation.y = i
	for i in 48:
		var p := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/48)*60
		block(p+Vector3.UP, Vector3(0.25,2,0.25),"303847")
		block(p+Vector3.UP*2,Vector3(0.27,0.34,0.27),"ffae39",0,true)
		block(p+Vector3.UP*0.22,Vector3(7.9,0.045,0.045),"ffb446",0,true).rotation.y = i*TAU/48
	for i in 12:
		var p := Vector3.FORWARD.rotated(Vector3.UP,(i+0.5)*TAU/12)*(21 if i%2 else 39)
		var size := Vector3(4,2.4,2.6)
		solid(p+Vector3.UP*1.2,size)
		block(p+Vector3.UP*1.2,size,"455264")
		for x in [-1.88,-1.45,1.45,1.88]:
			block(p+Vector3(x,1.2,0),Vector3(0.14,2.5,2.7),"212b38")
		block(p+Vector3.UP*1.8,Vector3(4.02,0.25,2.62),"ec8936")
		if i%3 == 0:
			block(p+Vector3.UP*5,Vector3(0.4,10,0.4),"283545")
			block(p+Vector3.UP*10,Vector3(0.48,1,0.48),"80ffff",0,true)
			solid(p+Vector3.UP*5,Vector3(0.4,10,0.4))
	for i in 10:
		var p := Vector3.FORWARD.rotated(Vector3.UP,i*0.628+0.34)*67
		block(p+Vector3.UP*6,Vector3(4,12,4),"374353",8)
		block(p+Vector3.UP*12,Vector3(5,1,5),"222934",8)
		for x in [-1,1]:
			block(p+Vector3(x,16,0),Vector3(0.3,8,0.3),"3c4652")
			block(p+Vector3(x,20,0),Vector3(0.34,0.45,0.34),"ff5c32",0,true)


