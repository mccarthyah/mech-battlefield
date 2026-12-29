extends RefCounted
## One continuous timeline. Vehicle and spaceship share the mech's skeleton,
## materials and skin. All hardpoints are specified in the kit's +Z forward space.
const Chassis := preload("res://addons/character_forge/runtime/scripts/mech/mech_chassis.gd")
const Kit := preload("res://addons/character_forge/runtime/scripts/mech/mech_equipment.gd")
const CLIP := "Vehicle to Mech to Spaceship"
const DURATION := 6.0
const FRAMES := 120

var rig: Skeleton3D
var kit: Kit
var chassis: Chassis
var links := {}
var packed := {}
var road := {}
var flight := {}
var windows := {}
var idle: Array[Transform3D] = []


func build(frame: Chassis, p: Dictionary) -> void:
	chassis = frame
	rig = frame.rig
	kit = frame.kit
	_fuselage()
	_launchers(int(p.get("missiles", 1)))
	for sign_x in [-1, 1]:
		var side := "L" if sign_x < 0 else "R"
		_side_modules(side, sign_x)
		_arm(side, sign_x, sign_x < 0 and int(p.get("gun", 1)) != 0)
	_lower_body()
	_configure_forms(p)
	# Keep the flight hardware folded against the spine at bind time.
	for item: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		var bind: int = item.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES][0]
		var bone := String(item.skin.get_bind_name(bind))
		if packed.has(bone):
			var mount: Transform3D = packed[bone]
			kit._transform(item, item.mesh, Transform3D(mount.basis, mount.origin - mount.basis * mount.origin))


func _pose(point: Vector3, rotation := Vector3.ZERO, size := 1.0) -> Transform3D:
	return Transform3D(Basis.from_euler(rotation).scaled(Vector3.ONE * size), point)


func _dock(bone: String, vehicle: Transform3D, ship: Transform3D, start: float, finish: float) -> void:
	road[bone] = vehicle
	flight[bone] = ship
	windows[bone] = Vector2(start, finish)


func _module(bone: String, rest: Transform3D, vehicle: Transform3D, ship: Transform3D, start: float, finish: float) -> void:
	chassis._bone(bone, "Chest", rest.origin)
	packed[bone] = rest
	var unpack := _unpack(bone)
	_dock(bone, vehicle * unpack, ship * unpack, start, finish)


func _configure_forms(p: Dictionary) -> void:
	var gear := int(p.get("running_gear", 0))
	_road_equipment(int(p.get("front_end", 0)), int(p.get("roof", 0)))
	if gear == 1:
		# Match the increase in tyre radius before placing the wheels.
		for bone in road:
			road[bone].origin.y += 0.24
	_ship_nose(int(p.get("nose", 0)))
	for s in [-1, 1]:
		var side := "L" if s < 0 else "R"
		_running_gear(side, s, gear)
		_ship_equipment(side, s, int(p.get("wings", 0)), int(p.get("engines", 0)))


func _unpack(bone: String) -> Transform3D:
	return Transform3D(packed[bone].basis.inverse(), Vector3.ZERO)


## Optional hardware folds into the torso. Give it a separate bone so
## its deployed shape never changes the other endpoint of the timeline.
func _accessory(name: String, target: Transform3D, vehicle: bool, axle := false) -> Vector3:
	var pivot := Vector3(0, 3.15, -0.1)
	var stowed := _pose(pivot, Vector3.ZERO, 0.17)
	var inactive := _pose(Vector3(0, 2.08 if vehicle else 0.9, 0), Vector3.ZERO, 0.17)
	_module(name, stowed, target if vehicle else inactive, inactive if vehicle else target, 0.36, 0.95)
	if axle:
		windows[name] = windows.FrontL
	return pivot


func _road_equipment(front: int, roof: int) -> void:
	if front != 0:
		var point := _accessory("Bumper", _pose(Vector3(0, 0.65, 2.52)), true)
		if front == 1:
			kit.piece("Crossbar", "Bumper", "steel", point, Vector3(2.94, 0.18, 0.22))
			kit.piece("Guard rail", "Bumper", "dark", point + Vector3.UP * 0.51, Vector3(1.23, 0.12, 0.14))
			for s in [-1, 1]:
				var mount: Vector3 = point + Vector3.RIGHT * s * 0.51
				kit.piece("Guard post", "Bumper", "dark", mount + Vector3.UP * 0.19, Vector3(0.14, 0.79, 0.17))
				kit.piece("Bumper mount", "Bumper", "dark", mount + Vector3.FORWARD * 0.24, Vector3(0.21, 0.23, 0.5))
				kit.piece("Fog lamp", "Bumper", "glow", point + Vector3(s * 1.18, 0, 0.13), Vector3(0.37, 0.13, 0.07))
		else:
			kit.fairing("Plough", "Bumper", "yellow", point + Vector3(0, 0, -0.21), point + Vector3(0, -0.43, 0.35), Vector2(3.31, 0.95), Vector2(3.72, 0.12))
			kit.piece("Blade edge", "Bumper", "steel", point + Vector3(0, -0.43, 0.36), Vector3(3.8, 0.17, 0.16))
			for s in [-1, 1]:
				kit.piece("Blade mount", "Bumper", "black", point + Vector3(s * 0.78, 0, -0.39), Vector3(0.23, 0.46, 0.53))
				kit.beam("Blade brace", "Bumper", "dark", point + Vector3(s * 1.13, 0.48, -0.21), point + Vector3(s * 1.25, -0.36, 0.38), 0.13)
	if roof != 0:
		var top := _accessory("RoofKit", _pose(Vector3(0, 1.91, -0.43)), true)
		kit.piece("Roof base", "RoofKit", "dark", top, Vector3(1.43, 0.18, 0.51))
		if roof == 1:
			for i in 4:
				var lamp := top + Vector3((i - 1.5) * 0.36, 0.18, 0.02)
				kit.piece("Rally housing", "RoofKit", "steel", lamp, Vector3(0.32, 0.32, 0.28))
				kit.piece("Rally light", "RoofKit", "glow", lamp + Vector3.BACK * 0.14, Vector3(0.23, 0.22, 0.06))
		else:
			kit.piece("Turret", "RoofKit", "blue", top + Vector3.UP * 0.27, Vector3(1.31, 0.54, 1.05))
			for s in [-1, 1]:
				var barrel := top + Vector3(s * 0.36, 0.3, 1.09)
				kit.piece("Turret barrel", "RoofKit", "steel", barrel, Vector3(0.23, 0.23, 1.46))
				kit.piece("Muzzle brake", "RoofKit", "dark", barrel + Vector3.BACK * 0.68, Vector3(0.32, 0.32, 0.44))
				kit.piece("Bore", "RoofKit", "black", barrel + Vector3.BACK * 0.91, Vector3(0.18, 0.18, 0.03))


func _running_gear(side: String, s: int, kind: int) -> void:
	if kind == 0:
		return
	var radius := 0.86 if kind == 1 else 0.55
	var width := 1.84 if kind == 1 else 1.68
	for axle in [-1, 1]:
		var tire := ("Front" if axle > 0 else "Rear") + side
		var span := 1.33 if kind == 3 else 1.53
		road[tire] = _pose(Vector3(s * width, radius, axle * span), Vector3.ZERO, radius / 0.62) * _unpack(tire)
	if kind == 1:
		# Fold the wheel arches on the same schedule as the tyres.
		var arch := "Fender" + side
		var center := _accessory(arch, _pose(Vector3(s * width, 1.79, 0)), true, true)
		for axle in [-1, 1]:
			kit.piece("Fender", arch, "blue", center + Vector3(0, 0, axle * 1.53), Vector3(0.95, 0.2, 1.38))
			kit.piece("Arch support", arch, "dark", center + Vector3(-s * 0.44, -0.14, axle * 1.53), Vector3(0.54, 0.32, 0.52))
	elif kind == 2:
		var middle := "Middle" + side
		var hub := _accessory(middle, _pose(Vector3(s * width, radius, 0)), true, true)
		kit.hub(middle, "black", hub, Vector3(0.52, radius * 2, radius * 2))
		kit.hub(middle, "steel", hub + Vector3.RIGHT * s * 0.26, Vector3(0.12, 0.78, 0.78))
		kit.hub(middle, "dark", hub + Vector3.RIGHT * s * 0.32, Vector3(0.08, 0.62, 0.62))
		kit.hub(middle, "yellow", hub + Vector3.RIGHT * s * 0.36, Vector3(0.09, 0.34, 0.34))
		kit.piece("Axle beam", middle, "dark", hub + Vector3(-s * 0.31, 0.17, 0), Vector3(0.37, 0.41, 3.08))
	else:
		var belt := "Tracks" + side
		var center := _accessory(belt, _pose(Vector3(s * width, 0.58, 0)), true, true)
		kit.piece("Tread", belt, "black", center, Vector3(0.66, 1.16, 3.87))
		kit.piece("Track skirt", belt, "blue", center + Vector3.UP * 0.61, Vector3(0.81, 0.24, 3.96))
		for j in 2:
			var hub := center + Vector3(s * 0.34, -0.09, (j - 0.5) * 0.85)
			kit.hub(belt, "dark", hub, Vector3(0.09, 0.77, 0.77))
			kit.hub(belt, "steel", hub + Vector3.RIGHT * s * 0.06, Vector3(0.06, 0.43, 0.43))
		for j in 5:
			kit.piece("Tread cleat", belt, "dark", center + Vector3(0, 0.21 * j - 0.44, 1.96), Vector3(0.67, 0.11, 0.09))


func _ship_equipment(side: String, s: int, wings: int, engines: int) -> void:
	var wing := "Wing" + side
	var fin := "Fin" + side
	var drive := "Drive" + side
	match wings:
		1:
			flight[wing] = _pose(Vector3(s * 0.82, 2.15, -0.59), Vector3(0, -s * 1.16, s * 0.08)) * _unpack(wing)
			flight[fin] = _pose(Vector3(s * 0.91, 2.45, -1.6), Vector3(0, 0, -s * 0.86)) * _unpack(fin)
		2:
			flight[wing] = _pose(Vector3(s * 0.81, 2.05, 0.31), Vector3(0, s * 0.29, s * 0.56)) * _unpack(wing)
			flight[fin] = _pose(Vector3(s * 0.95, 2.46, -1.7), Vector3(0, 0, -s * 0.94), 0.78) * _unpack(fin)
		3:
			flight[wing] = _pose(Vector3(s * 0.76, 2.16, 0.14), Vector3(0, 0, s * 0.38)) * _unpack(wing)
			var lower := "LowerWing" + side
			var base := _accessory(lower, _pose(Vector3(s * 0.87, 1.92, -0.24), Vector3(0, -s * 0.52, -s * 0.38)), false)
			kit.fairing("Lower airfoil", lower, "white", base + Vector3(s * 1.43, 0, -1.33), base + Vector3(s * 0.21, 0, 0.69), Vector2(3.02, 0.18), Vector2(0.57, 0.14))
			kit.fairing("Lower edge", lower, "yellow", base + Vector3(s * 2.79, 0, -1.33), base + Vector3(s * 0.43, 0, 0.69), Vector2(0.32, 0.21), Vector2(0.17, 0.16))
	if engines == 1:
		# Place the drives along the wing's local span, including on swept wings.
		var deployed: Transform3D = flight[wing] * Transform3D(packed[wing].basis, Vector3.ZERO)
		var pod := deployed * Vector3(s * 2.04, 0.07, -0.93)
		flight[drive] = _pose(pod, Vector3.ZERO, 0.9) * _unpack(drive)
		flight[fin] = _pose(pod + Vector3(0, 0.31, -0.24), Vector3(0, 0, -s * 0.27), 0.72) * _unpack(fin)
	elif engines == 2:
		var extra := "Booster" + side
		var base := _accessory(extra, _pose(Vector3(1.49 * s, 2.76, -1.13)), false)
		kit.piece("Booster casing", extra, "white", base, Vector3(0.72, 0.72, 2.36))
		kit.piece("Booster collar", extra, "yellow", base + Vector3.FORWARD * 0.81, Vector3(0.8, 0.8, 0.31))
		kit.piece("Booster exhaust", extra, "dark", base + Vector3.FORWARD * 1.21, Vector3(0.65, 0.65, 0.25))
		kit.piece("Booster jet", extra, "glow", base + Vector3.FORWARD * 1.35, Vector3(0.48, 0.48, 0.08))
		kit.piece("Booster intake", extra, "black", base + Vector3.BACK * 1.18, Vector3(0.49, 0.49, 0.1))


func _ship_nose(kind: int) -> void:
	if kind == 0:
		return
	flight.Nose = _pose(Vector3(0, 2.0, 0.38), Vector3.ZERO, 0.56) * _unpack("Nose")
	var base := _accessory("Bow", _pose(Vector3(0, 2.0, 1.61)), false)
	if kind == 1:
		for s in [-1, 1]:
			var root := base + Vector3(s * 0.67, 0, 0)
			var tip := base + Vector3(s * 1.03, -0.06, 2.23)
			kit.fairing("Prong", "Bow", "white", root, tip, Vector2(0.81, 0.8), Vector2(0.32, 0.29))
			kit.fairing("Prong trim", "Bow", "yellow", root + Vector3.UP * 0.4, tip + Vector3.UP * 0.14, Vector2(0.27, 0.06), Vector2(0.14, 0.04))
			kit.piece("Beacon", "Bow", "glow", tip, Vector3(0.24, 0.18, 0.1))
	else:
		kit.fairing("Heavy prow", "Bow", "blue", base, base + Vector3(0, -0.15, 1.51), Vector2(2.31, 0.99), Vector2(1.65, 0.55))
		kit.piece("Nose armour", "Bow", "yellow", base + Vector3(0, -0.14, 1.49), Vector3(1.8, 0.59, 0.3))
		kit.piece("Sensor slit", "Bow", "black", base + Vector3(0, -0.14, 1.65), Vector3(1.48, 0.28, 0.07))
		kit.piece("Scanner", "Bow", "glow", base + Vector3(0, -0.14, 1.7), Vector3(1.12, 0.11, 0.05))


func _launchers(rack: int) -> void:
	if rack == 0:
		return
	for side in [-1, 1]:
		var name := "BatteryL" if side < 0 else "BatteryR"
		var pivot := Vector3(side * 1.91, 3.99, -0.04)
		if rack == 2:
			pivot += Vector3(-side * 0.59, 0.85, -0.28)
		chassis._bone(name, "Chest", pivot)
		var flat := Vector3(-PI / 2, 0, 0)
		_dock(name, _pose(Vector3(side * 1.22, 1.32, -1.23), flat),
			_pose(Vector3(side * 1.9, 2.19, -0.54), flat), 0.14, 0.83)
		for item: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
			var part := String(item.name)
			if part.begins_with("missile pod") or part.begins_with("launcher") or part.begins_with("Rack ") or part.begins_with("Pod support"):
				if signf(item.get_aabb().get_center().x) == side:
					kit._transform(item, item.mesh, Transform3D.IDENTITY, name)


func _fuselage() -> void:
	var flat := Vector3(-PI / 2, 0, 0)
	_dock("Chest", _pose(Vector3(0, 1.01, 0.38), flat), _pose(Vector3(0, 2.1, 0.48), flat), 0.16, 0.77)
	_dock("Pelvis", _pose(Vector3(0, 0.85, -0.54)), _pose(Vector3(0, 2.0, -0.59)), 0.21, 0.76)
	_dock("Head", _pose(Vector3(0, 0.64, -0.54)), _pose(Vector3(0, 1.69, -0.46)), 0.03, 0.66)
	var nose := Vector3(0, 2.13, -0.96)
	_module("Prow", _pose(nose, flat, 0.65), _pose(Vector3(0, 0.87, 0.18)), _pose(Vector3(0, 2.03, 0.25)), 0.12, 0.87)
	kit.fairing("Bonnet", "Prow", "blue", nose, nose + Vector3(0, -0.1, 2.12), Vector2(2.16, 0.94), Vector2(1.64, 0.54))
	kit.fairing("Racing stripe", "Prow", "yellow", nose + Vector3(0, 0.47, 0), nose + Vector3(0, 0.18, 2.12), Vector2(0.45, 0.045), Vector2(0.27, 0.045))
	kit.piece("Splitter", "Prow", "dark", nose + Vector3(0, -0.34, 1.99), Vector3(1.92, 0.16, 0.76))
	kit.piece("Intake grille", "Prow", "black", nose + Vector3(0, -0.13, 2.13), Vector3(0.76, 0.21, 0.06))
	for side in [-1, 1]:
		kit.piece("Driving light", "Prow", "glow", nose + Vector3(side * 0.61, 0.01, 2.13), Vector3(0.35, 0.14, 0.08))
	var glass := Vector3(0, 2.63, -1.28)
	_module("Canopy", _pose(glass, flat, 0.65), _pose(Vector3(0, 1.29, -0.37)), _pose(Vector3(0, 2.34, -0.22)), 0.27, 0.86)
	kit.fairing("Cockpit", "Canopy", "black", glass, glass + Vector3(0, -0.06, 1.59), Vector2(1.65, 1.02), Vector2(1.22, 0.12))
	kit.fairing("Flight glass", "Canopy", "light", glass + Vector3(0, 0.51, 0.08), glass + Vector3(0, 0.03, 1.53), Vector2(1.41, 0.09), Vector2(1.08, 0.06))
	kit.piece("Roof arch", "Canopy", "blue", glass + Vector3(0, 0.48, -0.13), Vector3(1.63, 0.16, 0.58))
	var spear := Vector3(0, 2.18, -1.45)
	_module("Nose", _pose(spear, flat, 0.57), _pose(Vector3(0, 0.83, 0.25), Vector3.ZERO, 0.76), _pose(Vector3(0, 2.0, 1.61)), 0.43, 0.94)
	kit.fairing("Nose cone", "Nose", "white", spear, spear + Vector3(0, -0.1, 2.37), Vector2(1.86, 0.83), Vector2(0.12, 0.12))
	kit.fairing("Spine", "Nose", "yellow", spear + Vector3(0, 0.42, 0), spear + Vector3(0, -0.035, 2.37), Vector2(0.34, 0.06), Vector2(0.1, 0.04))

func _side_modules(side: String, s: int) -> void:
	var wing := "Wing" + side
	var hinge := Vector3(s * 0.81, 2.29, -1.02)
	_module(wing, _pose(hinge, Vector3(0, 0, s * 1.29), 0.63),
		_pose(Vector3(s * 0.18, 1.68, -1.41), Vector3.ZERO, 0.57),
		_pose(Vector3(s * 0.7, 2.12, 0.08)), 0.31, 0.92)
	kit.fairing("Delta wing", wing, "blue", hinge + Vector3(s * 1.45, 0, -1.54), hinge + Vector3(s * 0.27, 0, 1.15), Vector2(3.15, 0.17), Vector2(0.69, 0.14))
	kit.fairing("Leading edge", wing, "yellow", hinge + Vector3(s * 2.86, 0, -1.55), hinge + Vector3(s * 0.54, 0, 1.16), Vector2(0.42, 0.19), Vector2(0.21, 0.16))
	kit.fairing("Wing flash", wing, "white", hinge + Vector3(s * 2.25, 0.09, -1.54), hinge + Vector3(s * 0.28, 0.085, 1.07), Vector2(0.22, 0.035), Vector2(0.11, 0.035))
	kit.piece("Wing light", wing, "glow", hinge + Vector3(s * 2.91, 0.04, -1.49), Vector3(0.32, 0.13, 0.21))
	var pod := "Drive" + side
	var mount := Vector3(s * 0.61, 3.1, -1.2)
	_module(pod, _pose(mount, Vector3(PI / 2, 0, 0), 0.65),
		_pose(Vector3(s * 0.83, 1.03, -1.35)), _pose(Vector3(s * 0.98, 2.13, -1.39)), 0.22, 0.78)
	kit.piece("Drive housing", pod, "blue", mount, Vector3(0.91, 0.86, 1.88))
	kit.piece("Thruster rim", pod, "steel", mount + Vector3(0, 0, -0.97), Vector3(0.83, 0.78, 0.25))
	kit.piece("Thruster well", pod, "black", mount + Vector3(0, 0, -1.1), Vector3(0.69, 0.61, 0.12))
	for y in [-0.14, 0.14]:
		kit.piece("Plasma vent", pod, "glow", mount + Vector3(0, y, -1.17), Vector3(0.57, 0.12, 0.07))
	var fin := "Fin" + side
	var tail := Vector3(s * 0.97, 3.52, -1.04)
	_module(fin, _pose(tail, Vector3.ZERO, 0.8),
		_pose(Vector3(s * 1.18, 1.18, -1.61), Vector3(0, 0, -s * 0.25), 0.58),
		_pose(Vector3(s * 1.09, 2.41, -1.58), Vector3(0, 0, -s * 0.38)), 0.53, 0.97)
	kit.fairing("Rudder", fin, "yellow", tail + Vector3(0, 0.68, -0.66), tail + Vector3(0, 0.03, 0.75), Vector2(0.14, 1.48), Vector2(0.16, 0.2))
	for axle in [-1, 1]:
		var tire := ("Front" if axle > 0 else "Rear") + side
		var pivot := Vector3(s * 0.87, 2.83 + axle * 0.54, -0.84)
		_module(tire, _pose(pivot, Vector3.ZERO, 0.78),
			_pose(Vector3(s * 1.68, 0.62, axle * 1.46)),
			_pose(Vector3(s * 0.75, 1.77, axle * 0.72), Vector3(0, 0, -s * PI / 2)), 0.01, 0.45)
		_suspension(tire, pivot, s, axle)
		kit.hub(tire, "black", pivot, Vector3(0.53, 1.24, 1.24))
		kit.hub(tire, "steel", pivot + Vector3.RIGHT * s * 0.26, Vector3(0.12, 0.91, 0.91))
		kit.hub(tire, "dark", pivot + Vector3.RIGHT * s * 0.33, Vector3(0.08, 0.72, 0.72))
		kit.hub(tire, "yellow", pivot + Vector3.RIGHT * s * 0.38, Vector3(0.1, 0.39, 0.39))


## A telescoping link joins each wheel to the chassis even when the
## wheels are on the floor and the body is already lifting.
func _suspension(tire: String, pivot: Vector3, side: int, axle: int) -> void:
	var bone := "Link" + tire
	var attachment := Vector3(0.61 * side, 2.76 - axle * 0.27, -0.16)
	chassis._bone(bone, "Chest", attachment)
	var id := rig.find_bone(bone)
	var delta := pivot - attachment
	var rest := Transform3D(Basis.looking_at(delta, Vector3.RIGHT, true), attachment)
	var chest := rig.get_bone_global_rest(rig.find_bone("Chest"))
	rig.set_bone_rest(id, chest.affine_inverse() * rest)
	rig.reset_bone_pose(id)
	kit.panel.skin.set_bind_pose(kit.panel.skin.get_bind_count() - 1, rest.affine_inverse())
	kit.beam("Suspension", bone, "steel", attachment, pivot, 0.19)
	kit.beam("Hydraulic sleeve", bone, "dark", attachment, attachment.lerp(pivot, 0.56), 0.28)
	links[bone] = {"wheel": rig.find_bone(tire), "length": delta.length()}


func _link_pose(id: int, link: Dictionary, poses: Array[Transform3D]) -> Transform3D:
	var anchor := poses[rig.get_bone_parent(id)] * rig.get_bone_rest(id).origin
	var axis := poses[link.wheel].origin - anchor
	var basis := Basis.looking_at(axis, Vector3.RIGHT, true)
	basis.z *= axis.length() / link.length
	return Transform3D(basis, anchor)


func _arm(side: String, s: int, gun: bool) -> void:
	var fold := Vector3(-PI / 2, 0, 0)
	_dock("Shoulder" + side, _pose(Vector3(s * 0.99, 1.03, 1.27), Vector3(-1.25, 0, 0)),
		_pose(Vector3(s * 0.98, 2.03, 0.97), fold), 0.21, 0.81)
	_dock("Elbow" + side, _pose(Vector3(s * 1.17, 0.83, 0.18), fold),
		_pose(Vector3(s * 1.38, 2.0, 0.34), fold), 0.14, 0.78)
	var wrist := Vector3.ZERO if gun else fold
	_dock("Hand" + side, _pose(Vector3(s * 0.64, 0.79, 0.42), wrist),
		_pose(Vector3(s * 1.53, 1.93, 0.89), wrist), 0.06, 0.75)


func _lower_body() -> void:
	if chassis.style == Chassis.Type.TRACKS:
		_dock("Bogies", _pose(Vector3(0, 0.63, 0), Vector3.ZERO, 0.78),
			_pose(Vector3(0, 1.79, -0.27), Vector3.ZERO, 0.8), 0.46, 0.88)
	for i in chassis.legs.size():
		var leg: Dictionary = chassis.legs[i]
		var s := signf(leg.joints[0].x)
		var row := floori(i / 2.0)
		var x := s * (0.97 - 0.32 * row)
		var a := Vector3(x, 0.86, 0.1)
		var b := Vector3(x, 0.86, -0.68)
		var c := Vector3(x, 0.86, -1.58)
		var upper: Vector3 = leg.joints[1] - leg.joints[0]
		var lower: Vector3 = leg.joints[2] - leg.joints[1]
		var hip := Basis(Quaternion(upper.normalized(), Vector3.FORWARD))
		var knee := Basis(Quaternion(lower.normalized(), Vector3.FORWARD))
		var lift := Vector3(0.29 * s, 1.08, -0.21)
		_dock(leg.bones[0], Transform3D(hip, a), Transform3D(hip, a + lift), 0.22, 0.79)
		_dock(leg.bones[1], Transform3D(knee, b), Transform3D(knee, b + lift), 0.24, 0.84)
		_dock(leg.bones[2], _pose(c), _pose(c + lift), 0.49, 0.91)

## Bake global docking positions back to parent-relative keys. Missing
## channels in ordinary clips must reset, e.g. a folded wing after preview.
func bake(player: AnimationPlayer) -> void:
	player.play("Idle")
	player.seek(0.0, true)
	var library := player.get_animation_library("")
	var anim := Animation.new()
	anim.length = DURATION
	var tracks := {}
	_dock("Root", Transform3D.IDENTITY, Transform3D.IDENTITY, 0, 1)
	for i in rig.get_bone_count():
		idle.append(rig.get_bone_global_pose(i))
		var bone := String(rig.get_bone_name(i))
		if not road.has(bone) and not links.has(bone):
			continue
		var path := NodePath(Chassis.PATH + bone)
		var channels := [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]
		if packed.has(bone) or links.has(bone) or bone == "Bogies":
			channels.append(Animation.TYPE_SCALE_3D)
		tracks[i] = anim.get_track_count()
		for kind in channels:
			var index := anim.add_track(kind)
			anim.track_set_path(index, path)
			for name in library.get_animation_list():
				var normal := library.get_animation(name)
				if normal.find_track(path, kind) < 0:
					var reset := normal.add_track(kind)
					normal.track_set_path(reset, path)
					var rest := rig.get_bone_rest(i)
					_key(normal, reset, 0.0, rest)
					_key(normal, reset, normal.length, rest)
	for frame in FRAMES + 1:
		var time := DURATION * frame / FRAMES
		var progress := time * 2 / DURATION - 1.0
		var destination := road if progress < 0.0 else flight
		var travel := clampf((absf(progress) - 0.09) / 0.91, 0, 1)
		var poses := idle.duplicate()
		for i in tracks:
			var name := String(rig.get_bone_name(i))
			var pose: Transform3D
			if links.has(name):
				pose = _link_pose(i, links[name], poses)
			else:
				var window: Vector2 = windows[name]
				var amount := smoothstep(window.x, window.y, travel)
				var goal: Transform3D = destination[name]
				pose = idle[i].interpolate_with(goal, amount)
				if name == "Head":
					# Retract into the rotating torso instead of crossing the waist.
					var chest := rig.get_bone_parent(i)
					var docked: Vector3 = destination.Chest.affine_inverse() * goal.origin
					pose.origin = poses[chest] * rig.get_bone_rest(i).origin.lerp(docked, amount)
				elif name != "Root":
					pose.origin.y += 0.41 * sin(PI * amount)
			poses[i] = pose
			var parent := rig.get_bone_parent(i)
			var local: Transform3D = poses[parent].affine_inverse() * pose if parent >= 0 else pose
			var first: int = tracks[i]
			_key(anim, first, time, local)
			_key(anim, first + 1, time, local)
			if packed.has(name) or links.has(name) or name == "Bogies":
				_key(anim, first + 2, time, local)
	library.add_animation(CLIP, anim)


func _key(anim: Animation, track: int, time: float, pose: Transform3D) -> void:
	match anim.track_get_type(track):
		Animation.TYPE_POSITION_3D:
			anim.position_track_insert_key(track, time, pose.origin)
		Animation.TYPE_ROTATION_3D:
			anim.rotation_track_insert_key(track, time, pose.basis.get_rotation_quaternion())
		Animation.TYPE_SCALE_3D:
			anim.scale_track_insert_key(track, time, pose.basis.get_scale())
