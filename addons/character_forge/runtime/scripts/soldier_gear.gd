extends "res://addons/character_forge/runtime/scripts/wardrobe_parts.gd"
## All plates are children of the segment they protect. Keep joint pivots free.


var signal_lamp := _metal("ffffff")


func _init() -> void:
	fabric.metallic = 0.32
	fabric.roughness = 0.54
	dark.albedo_color = Color("16212b")
	gem.emission_enabled = true
	gem.emission = Color("17bbda")


func chest(parent: Node3D, id: String) -> void:
	if id == "none":
		return
	root = parent
	var heavy := id == "siege"
	part("NeckSeal", M.profile([Vector4(0.079, 0.265, 0.079, 0),
		Vector4(0.059, 0.319, 0.062, 0), Vector4(0.056, 0.359, 0.058, 0)]), dark)
	part("Carrier", M.profile([Vector4(0.132, 0.113, 0.113, 0),
		Vector4(0.151, 0.2, 0.123, 0), Vector4(0.153, 0.253, 0.115, 0),
		Vector4(0.084, 0.29, 0.089, 0)], 16, 0.68), dark)
	if id in Catalog.ENEMY_KITS:
		signal_lamp.albedo_color = Color(Catalog.ENEMY_KITS[id].light)
		signal_lamp.emission_enabled = true
		signal_lamp.emission = signal_lamp.albedo_color
		_combat_chest(id)
		return
	for s: float in [-1, 1]:
		var x := s * 0.069
		var plate := part("ChestPlate", M.profile([Vector4(0.041, -0.059, 0.012, 0),
			Vector4(0.065, -0.032, 0.024, 0), Vector4(0.065, 0.036, 0.027, 0),
			Vector4(0.05, 0.058, 0.016, 0)], 12, 0.5), fabric, Vector3(x, 0.207, 0.112))
		plate.rotation.y = s * 0.26
		bar("Chevron", dark, Vector3(s * 0.019, 0.19, 0.153), Vector3(s * 0.112, 0.226, 0.128), 0.009)
		bar("Signal", gem, Vector3(s * 0.027, 0.194, 0.159), Vector3(s * 0.084, 0.216, 0.144), 0.003)
		box("BackPlate", fabric, Vector3(x, 0.202, -0.113), Vector3(0.093, 0.132, 0.036)).rotation.y = -s * 0.29
	if heavy:
		for i in 3:
			var y := 0.051 + i * 0.037
			part("AbdominalPlate", M.profile([Vector4(0.131, y, 0.115, 0),
				Vector4(0.144, y + 0.01, 0.128, 0), Vector4(0.145, y + 0.034, 0.129, 0)], 16, 0.66), shadow if i == 1 else fabric)
		box("PowerCell", shadow, Vector3(0, 0.19, -0.136), Vector3(0.075, 0.177, 0.055))
		for i in 4:
			box("CoolingFin", gem if i == 0 else dark, Vector3(0, 0.24 - i * 0.03, -0.165), Vector3(0.055, 0.012, 0.006))
	else:
		for i in range(-2, 3):
			var pos := Vector3(i * 0.046, 0.119, 0.126 - 0.006 * i * i)
			box("UtilityPouch", shadow, pos, Vector3(0.042, 0.069, 0.036)).rotation.y = i * 0.24
			box("Flap", fabric, pos + Vector3(0, 0.02, 0.017), Vector3(0.043, 0.023, 0.014)).rotation.y = i * 0.24


func arm(joints: Dictionary, side: float, id: String) -> void:
	if id == "none":
		return
	root = joints.upper
	if id in Catalog.ENEMY_KITS:
		_combat_arm(joints, side, id)
		return
	var heavy := id == "siege"
	var offset := Vector3(side * 0.017, 0, 0)
	var size := Vector3.ONE if heavy else Vector3(0.83, 0.68, 0.87)
	part("Pauldron", M.profile([Vector4(0.073, -0.067, 0.08, 0),
		Vector4(0.079, -0.049, 0.086, 0), Vector4(0.073, 0.02, 0.082, 0),
		Vector4(0.049, 0.05, 0.06, 0), Vector4(0.001, 0.055, 0.001, 0)], 12, 0.65), fabric, offset, size)
	part("PauldronEdge", M.profile([Vector4(0.074, -0.068, 0.081, 0),
		Vector4(0.08, -0.053, 0.087, 0)], 12, 0.65), shadow, offset, size)
	if heavy:
		root = joints.fore
		part("Bracer", M.profile([Vector4(0.046, -0.106, 0.049, 0),
			Vector4(0.055, -0.084, 0.056, 0), Vector4(0.058, -0.019, 0.061, 0)], 10, 0.68), fabric)
		box("WristDisplay", gem, Vector3(0, -0.057, 0.058), Vector3(0.024, 0.039, 0.005))


func leg(joints: Dictionary, side: float, width: float, p: ForgeCharacterParams) -> void:
	root = joints.thigh
	if p.outfit == "patrol":
		var pos := Vector3(side * 0.059 * width, -0.071, 0.012)
		box("CargoPocket", dark, pos, Vector3(0.032, 0.078, 0.089))
		box("CargoFlap", silver, pos + Vector3(side * 0.015, 0.024, 0), Vector3(0.008, 0.014, 0.078))
	elif p.outfit == "vector" and p.armor != "siege":
		bar("LegSeam", gem, Vector3(side * width * 0.045, -0.024, 0.062),
			Vector3(side * width * 0.031, -0.098, 0.061), 0.004)
	if p.armor == "none":
		return
	if p.armor in ["siege","breacher","warden","titan"] and not Catalog.has_skirt(p.outfit):
		part("ThighPlate", M.profile([Vector4(0.035, -0.116, 0.013, 0.058),
			Vector4(0.054, -0.086, 0.023, 0.059), Vector4(0.058, -0.027, 0.021, 0.061)], 12, 0.55),
			fabric, Vector3.ZERO, Vector3(width, 1, 1))
	root = joints.shin
	if p.armor in ["breacher","warden","titan"]:
		var scale_x := width * (1.13 if p.armor == "titan" else 1.0)
		part("Greave", M.profile([Vector4(0.032, -0.142, 0.018, 0.043),
			Vector4(0.049, -0.113, 0.021, 0.053), Vector4(0.055, -0.039, 0.024, 0.055),
			Vector4(0.039, -0.016, 0.012, 0.063)], 10, 0.52), shadow if p.armor == "breacher" else fabric,
			Vector3.ZERO, Vector3(scale_x, 1, 1))
		box("ShinStripe", signal_lamp if p.armor == "warden" else dark, Vector3(0, -0.083, 0.076),
			Vector3(0.013, 0.071, 0.007))
	if p.armor == "titan" and not Catalog.has_skirt(p.outfit):
		root = joints.thigh
		box("HipGuard", shadow, Vector3(side*0.072*width, -0.067, 0.017), Vector3(0.037*width, 0.113, 0.106))
		root = joints.shin
	part("KneeGuard", M.profile([Vector4(0.024, -0.046, 0.012, 0.056),
		Vector4(0.049, -0.012, 0.026, 0.058), Vector4(0.048, 0.026, 0.025, 0.057),
		Vector4(0.026, 0.041, 0.014, 0.052)], 10, 0.62), fabric, Vector3.ZERO, Vector3(width, 1, 1))


## A tapered breastplate with a bevel around its lower edge.
func _plate(label: String, mat: Material, pos: Vector3, span: Vector3, taper := 0.65) -> MeshInstance3D:
	return part(label, M.profile([Vector4(taper, -1, 0.56, 0),
		Vector4(0.95, -0.62, 0.96, 0), Vector4(1, 0.65, 1, 0),
		Vector4(0.78, 1, 0.68, 0)], 12, 0.46), mat, pos, span)


func _combat_chest(id: String) -> void:
	_plate("Spine", shadow, Vector3(0, 0.2, -0.115), Vector3(0.095, 0.092, 0.034))
	match id:
		"runner":
			# Split webbing with an open midriff and one slung radio.
			for s: float in [-1, 1]:
				sweep("Webbing", shadow, [Vector3(s*0.093, 0.268, -0.085),
					Vector3(s*0.091, 0.355, 0.092), Vector3(s*0.119, 0.208, 0.151),
					Vector3(s*0.057, 0.121, 0.122)], Vector4(0.018, 0.025, 0.021, 0.018), 0.55)
				_plate("ChestPlate", fabric, Vector3(s*0.085, 0.207, 0.119),
					Vector3(0.036, 0.061, 0.019)).rotation.z = -s*0.31
				bar("RunningLight", signal_lamp, Vector3(s*0.042, 0.15, 0.142),
					Vector3(s*0.086, 0.216, 0.141), 0.004)
			_plate("Radio", dark, Vector3(0, 0.137, 0.125), Vector3(0.045, 0.029, 0.026))
			box("RadioLED", signal_lamp, Vector3(0, 0.14, 0.152), Vector3(0.043, 0.008, 0.004))
		"trooper":
			_plate("ChestPlate", fabric, Vector3(0, 0.212, 0.112), Vector3(0.132, 0.073, 0.032))
			box("ServiceBar", shadow, Vector3(0, 0.22, 0.145), Vector3(0.196, 0.038, 0.008))
			for i in 3:
				box("ServiceLight", signal_lamp, Vector3(0.035 + 0.019*i, 0.221, 0.151), Vector3(0.011, 0.02, 0.005))
			for s: float in [-1,1]:
				box("WebStrap", shadow, Vector3(s*0.087, 0.264, 0.076), Vector3(0.045, 0.055, 0.108)).rotation.x = 0.26
				box("Latch", silver, Vector3(0.091*s, 0.177, 0.143), Vector3(0.027, 0.014, 0.006))
			for i in 4:
				var x := (i-1.5) * 0.051
				var pos := Vector3(x, 0.104, 0.122 - x*x)
				box("Magazine", shadow, pos, Vector3(0.045, 0.085, 0.041))
				box("RetentionBand", dark, pos + Vector3(0, -0.003, 0.021), Vector3(0.046, 0.023, 0.004))
		"breacher":
			_plate("ChestPlate", fabric, Vector3(0, 0.18, 0.112), Vector3(0.137, 0.103, 0.042), 0.83)
			_plate("BlastInsert", dark, Vector3(0, 0.173, 0.153), Vector3(0.11, 0.057, 0.012))
			for i in range(-2,3):
				box("WarningStripe", gold, Vector3(i*0.035, 0.173, 0.166), Vector3(0.019, 0.06, 0.005)).rotation.z = -0.49
			for s: float in [-1,1]:
				bar("PressureTank", silver, Vector3(s*0.072, 0.088, -0.144), Vector3(s*0.072, 0.262, -0.144), 0.042)
				box("TankBand", dark, Vector3(s*0.072, 0.18, -0.144), Vector3(0.09, 0.051, 0.09))
		"warden":
			_plate("ChestPlate", fabric, Vector3(0, 0.202, 0.113), Vector3(0.136, 0.081, 0.034), 0.36)
			for i in 3:
				_plate("AbdominalPlate", shadow, Vector3(0, 0.071 + 0.035*i, 0.115),
					Vector3(0.091 + i*0.011, 0.019, 0.022))
			for s: float in [-1,1]:
				var vane := Vector3(s*0.132, 0.28, -0.146)
				_plate("FieldVane", shadow, vane, Vector3(0.028, 0.155, 0.042)).rotation.z = -0.31*s
				box("VaneLight", signal_lamp, vane + Vector3(s*0.031, 0.098, 0.042), Vector3(0.013, 0.094, 0.008)).rotation.z = -0.31*s
				bar("Trim", gold, Vector3(0, 0.159, 0.154), Vector3(s*0.118, 0.259, 0.141), 0.006)
			box("FieldSocket", dark, Vector3(0, 0.207, 0.154), Vector3(0.093, 0.093, 0.014)).rotation.z = PI/4
			box("FieldCore", signal_lamp, Vector3(0, 0.207, 0.165), Vector3(0.051, 0.051, 0.012)).rotation.z = PI/4
		"titan":
			for i in 3:
				var y := 0.075 + i*0.043
				_plate("AbdominalPlate", shadow, Vector3(0, y, 0), Vector3(0.148, 0.027, 0.141), 0.9)
				box("Lock", dark, Vector3(0, y, 0.141), Vector3(0.105, 0.023, 0.012))
			for s: float in [-1,1]:
				_plate("ChestPlate", fabric, Vector3(s*0.071, 0.213, 0.112),
					Vector3(0.084, 0.086, 0.055)).rotation.y = s*0.22
				_plate("Exhaust", dark, Vector3(s*0.103, 0.218, -0.135), Vector3(0.05, 0.127, 0.066))
				for i in 4:
					box("Vent", signal_lamp if i == 0 else shadow, Vector3(s*0.103, 0.293-i*0.035, -0.201), Vector3(0.068, 0.019, 0.009))
				for i in 3:
					box("Sink", dark, Vector3(s*0.101, 0.244-i*0.02, 0.166), Vector3(0.047, 0.009, 0.013)).rotation.y = s*0.22
			part("ReactorRim", M.torus(0.046, 0.075), dark, Vector3(0, 0.207, 0.174), Vector3(1,1,0.73)).rotation.x = PI/2
			oval("Reactor", signal_lamp, Vector3(0, 0.207, 0.174), Vector3(0.053, 0.038, 0.017))
			oval("Hub", dark, Vector3(0, 0.207, 0.19), Vector3(0.03, 0.022, 0.008))


func _combat_arm(joints: Dictionary, side: float, id: String) -> void:
	var guard := id == "breacher" and side < 0
	var big := guard or id == "titan"
	var pos := Vector3(side*0.022, 0, 0)
	if id == "runner":
		_plate("Pauldron", fabric, Vector3(side*0.046, -0.021, 0), Vector3(0.021, 0.041, 0.057))
		return
	if id == "warden":
		for i in 3:
			var edge := Vector3(side*(0.027 + 0.011*i), 0.04-i*0.035, 0)
			_plate("Pauldron", fabric, edge, Vector3(0.078, 0.027, 0.09)).rotation.z = side*0.24
			box("Rank", gold, edge + Vector3(0, -0.013, 0.089), Vector3(0.096, 0.007, 0.005)).rotation.z = side*0.24
	elif big:
		_plate("Pauldron", fabric, pos, Vector3(0.103, 0.084, 0.112), 0.92)
		_plate("Cap", shadow, pos + Vector3(0, 0.07, 0), Vector3(0.09, 0.026, 0.103))
		_plate("Rim", shadow, pos - Vector3.UP*0.068, Vector3(0.108, 0.021, 0.117))
		for i in 3:
			box("Stack", dark, Vector3(side*0.068, 0.042-i*0.021, 0.113), Vector3(0.074, 0.012, 0.007))
	else:
		_plate("Pauldron", fabric, pos, Vector3(0.062, 0.055, 0.076))
		box("UnitPatch", dark, Vector3(side*0.082, 0, 0), Vector3(0.009, 0.051, 0.054))
	if id == "trooper":
		return
	root = joints.fore
	_plate("Bracer", fabric, Vector3(0, -0.065, 0), Vector3(0.066 if big else 0.053, 0.052, 0.067 if big else 0.057))
	if guard:
		var center := Vector3(-0.066, -0.046, 0.044)
		_plate("BlastShield", dark, center, Vector3(0.033, 0.145, 0.134), 0.87)
		_plate("ShieldFace", fabric, center - Vector3.RIGHT*0.023, Vector3(0.025, 0.13, 0.115))
		for i in range(-1,2):
			box("WarningStripe", gold, center+Vector3(-0.049, i*0.043, 0), Vector3(0.006, 0.018, 0.15)).rotation.x = -0.29
	elif big:
		for i in 3:
			box("GauntletLock", dark, Vector3(side*0.02, -0.036-i*0.026, 0.065), Vector3(0.066, 0.014, 0.009))
	else:
		box("WristDisplay", signal_lamp, Vector3(0, -0.057, 0.058), Vector3(0.026, 0.046, 0.006))
