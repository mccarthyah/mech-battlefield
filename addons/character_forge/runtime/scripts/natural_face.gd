extends RefCounted
## Shallow relief over the existing head profile keeps hairstyles, hats and
## beards interchangeable. All detail is baked to ordinary meshes for export.
const M = preload("res://addons/character_forge/runtime/scripts/mesh_factory.gd")


static func _bump(x: float, y: float) -> float:
	return exp(-x * x - y * y)


static func relief(x: float, y: float) -> float:
	x = absf(x)
	var bridge := 0.117 * _bump(x / 0.105, (y + 0.178) / 0.204)
	var tip := 0.123 * _bump(x / 0.11, (y + 0.293) / 0.074)
	var wing := 0.076 * _bump((x - 0.116) / 0.066, (y + 0.303) / 0.055)
	var socket := -0.061 * _bump((x - 0.36) / 0.234, (y + 0.061) / 0.115)
	var ridge := 0.029 * _bump((x - 0.35) / 0.257, (y - 0.066) / 0.09)
	var cheek := 0.043 * _bump((x - 0.48) / 0.225, (y + 0.235) / 0.146)
	var chin := 0.065 * _bump(x / 0.29, (y + 0.748) / 0.094)
	return bridge + tip + wing + socket + ridge + cheek + chin


## Interpolate the jaw and skull before applying the finer facial relief.
static func smooth_rows(rows: Array) -> Array:
	var result := []
	for i in rows.size() - 1:
		var a: Vector4 = rows[i]
		var b: Vector4 = rows[i + 1]
		var before: Vector4 = rows[maxi(i - 1, 0)]
		var after: Vector4 = rows[mini(i + 2, rows.size() - 1)]
		var step := 0.022 if a.y >= -0.53 and a.y < 0.20 else 0.052
		var steps := maxi(3, ceili((b.y - a.y) / step))
		for j in steps:
			result.append(a.cubic_interpolate(b, before, after, float(j) / steps))
	result.append(rows.back())
	return result


static func profile(rows: Array, power: float) -> ArrayMesh:
	const SIDES := 96
	# Sample more densely along the nose. Reuse this ring for every row.
	var ring := PackedVector3Array()
	for k in SIDES:
		var angle := TAU * k / SIDES
		angle -= 0.72 * sin(angle)
		var x := -signf(sin(angle)) * pow(absf(sin(angle)), power)
		var z := signf(cos(angle)) * pow(absf(cos(angle)), power)
		ring.append(Vector3(x, smoothstep(0.0, 0.35, cos(angle)), z))
	var points := PackedVector3Array()
	for row: Vector4 in rows:
		for sample in ring:
			var x := row.x * sample.x
			var z := row.w + row.z * sample.z
			if sample.y > 0 and row.y < 0.35:
				z += relief(x, row.y) * sample.y
			points.append(Vector3(x, row.y, z))
	return M._join_rings(points, SIDES)


## One almond-shaped surface per eye. Clip the iris to the lids and shade
## the upper edge, keeping the highlight smaller than the pupil.
static func eye(p: ForgeCharacterParams, side: float, pivot: float, depth: Callable) -> ArrayMesh:
	const COLS := 56
	const ROWS := 28
	var w := 0.174 * p.eye_size
	var h := 0.066 * p.eye_size
	var tilt := deg_to_rad(p.eye_tilt) * 0.6 + 0.045
	match p.eye_shape:
		"round": h *= 1.24
		"almond":
			w *= 1.06
			h *= 0.86
			tilt += 0.095
		"relaxed": h *= 0.64
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ink := Color("342127")
	for i in COLS + 1:
		var u := float(i) * 2.0 / COLS - 1.0
		var x := 0.358 * side * p.eye_spacing + u * w
		var curve := pow(maxf(0, 1.0 - u * u), 0.8)
		for j in ROWS + 1:
			var v := float(j) / ROWS
			var dy := (v * 2.0 - 0.89) * h * curve + u * w * tilt * side
			var r := Vector2(u * w * 0.776, dy - 0.008) / (0.058 * p.eye_size)
			var d := r.length()
			var color := Color("fff5ed").darkened(0.25 * pow(v, 4) + 0.12 * u * u)
			if d < 1.0:
				color = p.eye_color.lightened(maxf(0, -r.y) * 0.24).darkened(0.23)
				color = color.lerp(ink, smoothstep(0.76, 0.98, d))
				color = color.lerp(Color("170f18"), 1.0 - smoothstep(0.39, 0.5, d))
				if r.distance_to(Vector2(-0.32, 0.35)) < 0.16:
					color = Color.WHITE
			if v > 0.87 or v < 0.046:
				color = ink if v > 0.87 else ink.lightened(0.18)
			st.set_color(color)
			var z: float = depth.call(x, dy + pivot)
			st.add_vertex(Vector3(x, dy, z + 0.012 + 0.026 * curve * sin(PI * v)))
			if i < COLS and j < ROWS:
				var k := i * (ROWS + 1) + j
				var next := k + ROWS + 1
				for index in [k, k + 1, next, next, k + 1, next + 1]:
					st.add_index(index)
	st.generate_normals()
	return st.commit()
