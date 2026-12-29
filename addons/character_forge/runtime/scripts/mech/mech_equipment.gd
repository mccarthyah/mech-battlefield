extends RefCounted
## The kit uses rigid, single-bone meshes in skeleton rest space. Edit copies
## of the vertex buffers so all pieces follow the original animation tracks.
static var shaded_meshes := {}
var panel: MeshInstance3D
var hub_source: MeshInstance3D
var paints: Dictionary


func fit(items: Array, materials: Dictionary, p: Dictionary, rig: Skeleton3D) -> void:
	paints = materials
	var left_wrist := rig.get_bone_global_rest(rig.find_bone("HandR")).origin
	var right_wrist := rig.get_bone_global_rest(rig.find_bone("HandL")).origin
	var palm_axis := left_wrist
	for item: MeshInstance3D in items:
		if item.name == "hand palm":
			palm_axis.z = item.get_aabb().get_center().z
		elif item.name == "chest armor":
			panel = item
		elif item.name == "ankle hub-1":
			hub_source = item
		item.mesh = _shaded(item.mesh, item.material_override == paints.steel)
	var armour := float(p.get("armor_scale", 1.0))
	var gun := int(p.get("gun", 1))
	var rack := int(p.get("missiles", 1))
	for item: MeshInstance3D in items:
		if not item.visible:
			continue
		var side := signf(item.get_aabb().get_center().x)
		var part := String(item.name)
		if part.begins_with("shoulder armor") or part.begins_with("shoulder bolt"):
			_resize(item, Vector3(side * 1.12, 3.46, 0), Vector3(armour, armour, armour))
		elif part.begins_with("knee shield") or part.begins_with("knee bolt"):
			_resize(item, Vector3(side * 0.86, 1.39, 0.31), Vector3(armour, armour, armour))
		elif part.begins_with("forearm") or part.begins_with("hazard") or part.begins_with("cuff"):
			_resize(item, Vector3(side * 1.77, 2.25, 0.03), Vector3(armour, 1, armour))
		elif rack == 2 and (part.begins_with("missile pod") or part.begins_with("launcher")):
			_transform(item, item.mesh, Transform3D(Basis.IDENTITY, Vector3(-side * 0.59, 0.85, -0.28)))
		elif gun == 2 and part.begins_with("muzzle"):
			# Keep each rim and bore concentric around the original axis.
			var twin := _copy(item, "Twin " + part)
			var pivot := Vector3(-1.86, 1.76, 1.0)
			var scale := Basis.from_scale(Vector3(0.67, 0.74, 1.9))
			var origin := pivot - scale * pivot
			_transform(twin, item.mesh, Transform3D(scale, origin + Vector3.RIGHT * 0.19))
			_transform(item, item.mesh, Transform3D(scale, origin + Vector3.LEFT * 0.19))
		elif part == "hand palm" or part == "thumb" or part.begins_with("finger"):
			# The kit faces +Z. HandR is the mech's left, HandL its weapon side.
			# Turn the template's curled fingertips (+Z) inward and mirror the
			# entire assembly across the body. Both wrists inherit elbow motion.
			var source := item.mesh
			var turn := Basis(Vector3.UP, PI / 2)
			var offset := Vector3(0, -0.115, 0)
			if part == "thumb":
				offset.y += 0.12
			var placement := Transform3D(turn, right_wrist + offset - turn * palm_axis)
			if gun == 0:
				var other := _copy(item, "Left " + part)
				_transform(other, source, placement, "HandL")
			var mirror := Transform3D(Basis.FLIP_X, left_wrist - Basis.FLIP_X * right_wrist)
			_transform(item, source, mirror * placement)
	piece("Wrist joint", "HandR", "dark", left_wrist + Vector3.DOWN * 0.075, Vector3(0.35, 0.23, 0.36))
	if gun == 0:
		piece("Weapon wrist joint", "HandL", "dark", right_wrist + Vector3.DOWN * 0.075, Vector3(0.35, 0.23, 0.36))
	if gun == 2:
		piece("Barrel shroud", "HandL", "yellow", Vector3(-1.86, 1.76, 0.86), Vector3(0.78, 0.64, 0.32))
		piece("Target sight", "HandL", "glow", Vector3(-1.86, 2.09, 0.9), Vector3(0.24, 0.09, 0.2))
	for side in [-1, 1]:
		if rack == 2:
			piece("Rack strut", "Chest", "dark", Vector3(side * 1.13, 4.02, -0.36), Vector3(0.5, 1.02, 0.46))
			piece("Rack hinge", "Chest", "yellow", Vector3(side * 1.32, 4.38, -0.29), Vector3(0.59, 0.2, 0.6))
		elif rack == 1:
			# The pods are chest-mounted, even when the pauldrons are off.
			piece("Pod support", "Chest", "dark", Vector3(side * 1.29, 3.65, -0.27), Vector3(1.1, 0.27, 0.35))
	var cab := int(p.get("cab", 0))
	if cab != 0:
		for item: MeshInstance3D in items:
			if item.name in ["head", "visor surround", "visor", "chin"]:
				item.visible = false
		_cab(cab)
	_helmet(int(p.get("sensor", 0)))
	_chest(int(p.get("breastplate", 0)))


## The source GLB has no normals. Split shared corners so the bevels and
## planar faces catch light independently. Cache only the fixed kit meshes.
func _shaded(source: Mesh, smooth: bool) -> Mesh:
	if shaded_meshes.has(source):
		return shaded_meshes[source]
	if source.surface_get_format(0) & Mesh.ARRAY_FORMAT_NORMAL:
		return source
	var surface := SurfaceTool.new()
	surface.create_from(source, 0)
	surface.deindex()
	if smooth:
		surface.generate_normals()
		surface.index()
		shaded_meshes[source] = surface.commit()
		return shaded_meshes[source]
	var arrays := surface.commit_to_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals := PackedVector3Array()
	for i in range(0, vertices.size(), 3):
		var face := Plane(vertices[i], vertices[i + 1], vertices[i + 2]).normal
		normals.append(face)
		normals.append(face)
		normals.append(face)
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var shaded := ArrayMesh.new()
	shaded.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	shaded_meshes[source] = shaded
	return shaded


func _cab(style: int) -> void:
	if style == 1:
		piece("Canopy", "Head", "blue", Vector3(0, 4.06, 0.08), Vector3(1.29, 0.62, 0.92))
		piece("Windscreen", "Head", "black", Vector3(0, 4.1, 0.49), Vector3(1.18, 0.42, 0.23))
		for side in [-1, 1]:
			piece("Window", "Head", "glow", Vector3(side * 0.27, 4.11, 0.61), Vector3(0.47, 0.21, 0.06))
		piece("Roof", "Head", "white", Vector3(0, 4.37, 0.12), Vector3(1.37, 0.13, 0.97))
	else:
		piece("Optic housing", "Head", "dark", Vector3(0, 4.13, 0.08), Vector3(0.81, 0.78, 0.83), PI / 4)
		piece("Lens ring", "Head", "steel", Vector3(0, 4.14, 0.49), Vector3(0.56, 0.56, 0.21), PI / 4)
		piece("Lens", "Head", "glow", Vector3(0, 4.14, 0.62), Vector3(0.42, 0.42, 0.14), PI / 4)
		piece("Pupil", "Head", "black", Vector3(0, 4.14, 0.7), Vector3(0.12, 0.32, 0.04))


func _helmet(style: int) -> void:
	match style:
		1:
			piece("Receiver", "Head", "dark", Vector3(0.42, 4.21, -0.06), Vector3(0.19, 0.4, 0.25))
			piece("Mast", "Head", "steel", Vector3(0.42, 4.69, -0.06), Vector3(0.058, 0.64, 0.058))
			piece("Beacon", "Head", "glow", Vector3(0.42, 5, -0.06), Vector3(0.09, 0.14, 0.09))
		2:
			for side in [-1, 1]:
				piece("Fin", "Head", "yellow", Vector3(side * 0.32, 4.48, 0.24), Vector3(0.105, 0.73, 0.13), -side * 0.72)
			piece("Crest", "Head", "white", Vector3(0, 4.36, 0.36), Vector3(0.23, 0.25, 0.27))
		3:
			piece("Brow", "Head", "yellow", Vector3(0, 4.32, 0.18), Vector3(1.04, 0.23, 0.94))
			for side in [-1, 1]:
				piece("Cheek", "Head", "blue", Vector3(side * 0.395, 4.07, 0.41), Vector3(0.17, 0.35, 0.32))


func _chest(style: int) -> void:
	match style:
		1:
			piece("Intake", "Chest", "black", Vector3(0, 3.42, 0.65), Vector3(0.69, 0.43, 0.09))
			for i in 3:
				piece("Louvre", "Chest", "steel", Vector3(0, 3.30 + i * 0.12, 0.71), Vector3(0.57, 0.046, 0.08))
		2:
			piece("Core housing", "Chest", "dark", Vector3(0, 3.36, 0.65), Vector3(0.59, 0.59, 0.16), PI / 4)
			piece("Core trim", "Chest", "steel", Vector3(0, 3.36, 0.73), Vector3(0.44, 0.44, 0.08), PI / 4)
			piece("Core", "Chest", "glow", Vector3(0, 3.36, 0.77), Vector3(0.31, 0.31, 0.07), PI / 4)


func _copy(source: MeshInstance3D, title: String) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = title
	item.skin = source.skin
	item.skeleton = source.skeleton
	item.material_override = source.material_override
	source.get_parent().add_child(item, true)
	return item


## Reuse the kit's panel profile and skin so new pieces export like originals.
func hub(bone: String, role: String, center: Vector3, size: Vector3) -> void:
	var item := _copy(hub_source, "Roller")
	item.material_override = paints[role]
	var box := hub_source.get_aabb()
	var basis := Basis.from_scale(size / box.size)
	_transform(item, hub_source.mesh, Transform3D(basis, center - basis * box.get_center()), bone)


func beam(title: String, bone: String, role: String, start: Vector3, end: Vector3, width: float) -> void:
	var size := Vector3(width, start.distance_to(end), width)
	var rotation := Basis(Quaternion(Vector3.UP, (end - start).normalized()))
	_panel(title, bone, role, start.lerp(end, 0.5), size, rotation)


func piece(title: String, bone: String, role: String, center: Vector3, size: Vector3, angle := 0.0) -> void:
	_panel(title, bone, role, center, size, Basis(Vector3.BACK, angle))


func _panel(title: String, bone: String, role: String, center: Vector3, size: Vector3, rotation: Basis) -> void:
	var source := panel
	var item := _copy(source, title)
	item.material_override = paints[role]
	var box := source.get_aabb()
	var basis := rotation * Basis.from_scale(size / box.size)
	_transform(item, source.mesh, Transform3D(basis, center - basis * box.get_center()), bone)


func _resize(item: MeshInstance3D, pivot: Vector3, factor: Vector3) -> void:
	if factor != Vector3.ONE:
		_transform(item, item.mesh, Transform3D(Basis.from_scale(factor), pivot - pivot * factor))


func _transform(item: MeshInstance3D, source: Mesh, xform: Transform3D, bone := "") -> void:
	var arrays := source.surface_get_arrays(0)
	arrays[Mesh.ARRAY_TANGENT] = null
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var normal_basis := xform.basis.inverse().transposed()
	for i in vertices.size():
		vertices[i] = xform * vertices[i]
		normals[i] = (normal_basis * normals[i]).normalized()
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	if xform.basis.determinant() < 0:
		var indices := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] == null:
			for i in vertices.size():
				indices.append(i)
		else:
			indices = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, indices.size(), 3):
			var first := indices[i]
			indices[i] = indices[i + 1]
			indices[i + 1] = first
		arrays[Mesh.ARRAY_INDEX] = indices
	if bone != "":
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		for bind in item.skin.get_bind_count():
			if item.skin.get_bind_name(bind) == bone:
				bones.fill(bind)
				break
		arrays[Mesh.ARRAY_BONES] = bones
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	item.mesh = mesh

## Convex tapered armour between two cross-sections. Each vertex is
## rigidly bound like the panels imported with the kit.
func fairing(title: String, bone: String, role: String, near: Vector3, far: Vector3, start: Vector2, end: Vector2) -> void:
	var item := _copy(panel, title)
	item.material_override = paints[role]
	var points: Array[Vector3] = []
	for i in 2:
		var center := near if i == 0 else far
		var size := start if i == 0 else end
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			points.append(center + Vector3(corner.x * size.x, corner.y * size.y, 0) * 0.5)
	var joint := -1
	for i in item.skin.get_bind_count():
		if item.skin.get_bind_name(i) == bone:
			joint = i
			break
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in [[0,1,2,3], [7,6,5,4], [0,4,5,1], [1,5,6,2], [2,6,7,3], [3,7,4,0]]:
		for corner in [0,1,2,0,2,3]:
			surface.set_bones(PackedInt32Array([joint, 0, 0, 0]))
			surface.set_weights(PackedFloat32Array([1, 0, 0, 0]))
			surface.add_vertex(points[face[corner]])
	surface.generate_normals()
	item.mesh = surface.commit()
