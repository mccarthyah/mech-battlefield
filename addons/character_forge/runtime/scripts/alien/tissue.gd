extends RefCounted
## Curved cross-sections with a transported frame. All detail is in the
## geometry and vertex colours so the exported model needs no custom shader.
const HIDE := 0
const SHELL := 1
const BONE := 2
const LIGHT := 3
const DARK := 4
const MUSCLE := Vector4(0.18, 1.57, 1.04, 0.12)
const PLATE := Vector4(0.16, 1.84, 0.92, 0.01)
const SPIKE := Vector4(0.85, 1.0, 0.24, 0.008)
const TUBE := Vector4(0.74, 1.15, 1.03, 0.68)
static var mottling: ImageTexture
var coarse := false
var mats: Array[StandardMaterial3D] = []


## Share one baked cellular pattern across materials, builds and exports.
static func _make_texture() -> ImageTexture:
	var cells := FastNoiseLite.new()
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	cells.frequency = 0.081
	cells.fractal_type = FastNoiseLite.FRACTAL_NONE
	var pores := FastNoiseLite.new()
	pores.frequency = 0.052
	pores.fractal_octaves = 5
	var image := Image.create(192,192,false,Image.FORMAT_RGB8)
	for y in 192:
		for x in 192:
			var grain := pores.get_noise_2d(x,y)
			var ridge := smoothstep(-1.0,-0.82,cells.get_noise_2d(x,y))
			var value := clampf(0.72+0.22*ridge+0.28*grain,0.41,1.0)
			image.set_pixel(x,y,Color(value,value,value))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _init(colors: Array) -> void:
	if not mottling:
		mottling = _make_texture()
	for i in 5:
		var mat := StandardMaterial3D.new()
		mat.resource_name = ["Dermis", "Chitin", "Keratin", "Photophore", "Membrane"][i]
		mat.albedo_color = Color(colors[i]) if i < 4 else Color(colors[0]).darkened(0.6)
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = [0.78, 0.59, 0.65, 0.19, 0.55][i]
		if i in [SHELL,HIDE]:
			mat.albedo_texture = mottling
		if i == LIGHT:
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = 0.78
		mats.append(mat)


func strand(parent: Node3D, a: Vector3, b: Vector3, r: float, kind: int,
		bend := Vector3.ZERO, depth := 1.0, profile := MUSCLE, ribs := 0) -> MeshInstance3D:
	var fine := r > 0.075
	var sides := 32 if fine else 12
	var steps := maxi(18 if fine else 9, ribs * 4)
	# A cheaper silhouette for small actors in distant crowds.
	if coarse:
		sides = 6 if fine else 4
		steps = 4 if fine else 2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axis := Vector3.RIGHT
	if absf((b-a).normalized().x) > 0.84:
		axis = Vector3.UP
	for i in steps + 1:
		var t := float(i) / steps
		var center := a.lerp(b, t) + bend * (4.0 * t * (1.0-t))
		var dir := (b-a + bend * (4.0 - 8.0*t)).normalized()
		var normal := axis.cross(dir).normalized()
		axis = dir.cross(normal)
		var radius := r * bezier_interpolate(profile.x, profile.y, profile.z, profile.w, t)
		var fold := pow(0.5 + 0.5 * cos(t * TAU * ribs), 3.0) if ribs else 0.0
		for j in sides:
			var angle := TAU * j / sides
			var groove := pow(absf(sin(angle * 3.0)), 6.0) if kind == SHELL else 0.0
			var point := center + (axis*cos(angle) + normal*sin(angle)*depth) * radius * (1.0 - 0.09*fold - 0.055*groove)
			var pigment := 0.94 - 0.26*fold - 0.12*groove
			if kind != LIGHT:
				pigment -= 0.21 * pow(absf(t*2-1), 3.0)
				pigment += 0.045 * sin(67*point.z + 4*sin(point.x*27) + 36*point.y)
			else:
				pigment = 1.0
			st.set_uv(Vector2(acos(clampf(cos(angle),-1,1))*r, t*a.distance_to(b))*2.8)
			st.set_color(Color(pigment, pigment, pigment))
			st.add_vertex(point)
	for k in steps * sides:
		var n := k + 1 if (k+1) % sides else k + 1 - sides
		for index in [k, n, n+sides, k, n+sides, k+sides]:
			st.add_index(index)
	# Close the ends, including the broad roots of horns and tendons.
	var last := steps * sides
	for j in range(1, sides-1):
		for index in [0, j+1, j, last, last+j, last+j+1]:
			st.add_index(index)
	st.generate_normals()
	st.set_material(mats[kind])
	var part := MeshInstance3D.new()
	part.mesh = st.commit()
	part.name = mats[kind].resource_name
	parent.add_child(part, true)
	return part
