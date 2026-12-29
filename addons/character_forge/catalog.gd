@tool
extends RefCounted
## JSON vocabulary shared by editor, runtime and CLI.
const Human = preload("res://addons/character_forge/runtime/scripts/character_params.gd")
const Gear = preload("res://addons/character_forge/runtime/scripts/wardrobe_catalog.gd")
const Machine = preload("res://addons/character_forge/runtime/scripts/mech/mech_params.gd")
const Animal = preload("res://addons/character_forge/runtime/scripts/creature/definition.gd")
const Alien = preload("res://addons/character_forge/runtime/scripts/alien/design.gd")
const KINDS := ["character", "mech", "creature", "alien"]
const ROLES := ["player", "ally", "npc", "enemy"]
const FIELDS := ["id","kind","role","seed","preset","overrides","health","speed","radius","height","form"]
const CAPSULES := {"character":[0.31,1.78], "mech":[0.46,1.85], "creature":[0.38,1.1], "alien":[0.42,1.8]}


static func presets(kind: String) -> Array:
	match kind:
		"character":
			var names := ["Stylized","Natural","Recon","Siege"]
			for id in Gear.ENEMY_KITS:
				names.append(id.capitalize())
			return names
		"creature": return Animal.PRESET_NAMES.duplicate()
		"alien": return Alien.PRESETS.keys()
		"mech":
			var names := []
			for item in Machine.PRESETS:
				names.append(item.name)
			return names
	return []


static func options(kind: String) -> Dictionary:
	var choices := {}
	var ranges := {}
	var colors := []
	match kind:
		"character":
			choices = {"body_style":["stylized","natural"], "hair_style":Human.HAIR_STYLES,
				"accessory":Human.ACCESSORIES, "hat":Gear.HATS.keys(), "armor":Gear.ARMOR.keys(),
				"outfit":Gear.OUTFITS.keys(), "cape":Gear.CAPES.keys(), "footwear":Gear.FOOTWEAR.keys(),
				"gloves":Gear.GLOVES.keys(), "facial_hair":Gear.FACIAL_HAIR.keys()}
			for key in Human.FACE_STYLES:
				choices[key] = Human.FACE_STYLES[key].keys()
			ranges = {"height":[1.45,2.05],"build":[0,1],"head_size":[0.82,1.18],
				"sleeve_length":[0,1],"bottom_length":[0,1]}
			for key in Human.FACE_RANGES:
				var limits: Vector2 = Human.FACE_RANGES[key]
				ranges[key] = [limits.x,limits.y]
			colors = Human.COLOURS + ["beard_color"]
		"mech":
			choices = Machine.STYLE_OPTIONS.duplicate(true)
			ranges = Machine.RANGES.duplicate(true)
			colors = Machine.COLOUR_ROLES.duplicate()
		"creature":
			choices = Animal.OPTIONS.duplicate(true)
			choices.effect_mode = [0,1,2]
			for key in Animal.SURFACE_REGIONS:
				choices[key] = ["Inherit"] + Animal.OPTIONS.surface
			for key in ["wing_span","wing_chord","eye_size","length","bulk","head_size","legs"]:
				ranges[key] = [0.7,1.35]
			for key in Animal.ANATOMY_CONTROLS + Animal.FACE_CONTROLS + Animal.PROPORTION_CONTROLS:
				ranges[key] = [0.6,1.5]
			for key in Animal.SURFACE_CONTROLS:
				ranges[key] = [0.25,2.0]
			colors = ["primary","secondary","accent","eye_color"]
		"alien":
			choices = {"form":Alien.FORMS,"head":Alien.HEADS,"crest":Alien.CRESTS,"pairs":[0,1,2,3]}
			ranges = Alien.LIMITS.duplicate(true)
	var info := {"presets":presets(kind),"choices":choices,"ranges":ranges,"hex_colors":colors}
	if kind == "character":
		info.enemy_defaults = {}
		for id in Gear.ENEMY_KITS:
			var kit: Dictionary = Gear.ENEMY_KITS[id]
			info.enemy_defaults[id.capitalize()] = {"health":kit.health, "speed":kit.speed}
	if kind == "alien":
		info.colors = Alien.PARTS
	if kind == "creature":
		info.attachments = Animal.ATTACHMENT_TYPES
	return info


static func describe() -> Dictionary:
	var kinds := {}
	for kind in KINDS:
		kinds[kind] = options(kind)
	return {"kinds":kinds, "roles":ROLES, "fields":FIELDS, "mech_forms":["mech","vehicle","spaceship"]}


static func _number(x: Variant) -> bool:
	return (x is int or x is float) and is_finite(x)


static func _hex(x: Variant) -> bool:
	return x is String and x.length() == 6 and Color.html_is_valid(x)


static func _choice(index: Variant, items: Array) -> int:
	if index is String:
		return items.find(index)
	if _number(index) and index >= 0 and index < items.size() and floor(index) == index:
		return int(index)
	return -1


static func _attachments(entries: Variant) -> bool:
	if not entries is Array or entries.size() > 12:
		return false
	var limits := {"kind":[0,Animal.ATTACHMENT_TYPES.size()-1], "angle":[-180,180],
		"along":[-0.8,0.8], "size":[0.3,2.0], "tilt":[-90,90]}
	for item in entries:
		if not item is Dictionary:
			return false
		for key in item:
			var x: Variant = item[key]
			if key == "mirror":
				if not x is bool:
					return false
			elif key not in limits or not _number(x) or x < limits[key][0] or x > limits[key][1]:
				return false
			elif key == "kind" and floor(x) != x:
				return false
	return true


## An empty string denotes a valid spec. IDs also serve as portable filenames.
static func validate(spec: Variant) -> String:
	if not spec is Dictionary:
		return "Expected an object"
	for field in spec:
		if field not in FIELDS:
			return "Unknown field %s" % [field]
	var id: Variant = spec.get("id")
	if not id is String or not id.is_valid_ascii_identifier() or id.length() > 64:
		return "id must be an ASCII identifier of up to 64 characters"
	var kind: Variant = spec.get("kind")
	if not kind is String or kind not in KINDS:
		return "Expected kind from %s" % [KINDS]
	if spec.get("role","npc") not in ROLES:
		return "Expected role from %s" % [ROLES]
	if spec.has("seed") and spec.has("preset"):
		return "Choose either a seed or a preset"
	if spec.has("preset") and spec.preset not in presets(kind):
		return "Unknown %s preset" % kind
	if spec.has("seed") and (not _number(spec.seed) or spec.seed < 0 or spec.seed > 4294967295 or floor(spec.seed) != spec.seed):
		return "seed must be a 32-bit unsigned integer"
	if spec.has("form") and (kind != "mech" or spec.form not in ["mech","vehicle","spaceship"]):
		return "form is only for mechs. For aliens set overrides.form"
	for key in ["health","speed","radius","height"]:
		if spec.has(key) and (not _number(spec[key]) or spec[key] <= 0):
			return "%s must be positive" % key
	if spec.get("height",CAPSULES[kind][1]) < 2.0*spec.get("radius",CAPSULES[kind][0]):
		return "Collision height must be at least twice the radius"
	var props: Variant = spec.get("overrides",{})
	if not props is Dictionary:
		return "overrides must be an object"
	var info := options(kind)
	for key in props:
		var x: Variant = props[key]
		if key in info.choices:
			if _choice(x,info.choices[key]) < 0:
				return "Invalid %s. Choose from %s" % [key,info.choices[key]]
		elif key in info.ranges:
			var limits: Array = info.ranges[key]
			if not _number(x) or x < limits[0] or x > limits[1]:
				return "%s outside %s" % [key,limits]
		elif key in info.hex_colors:
			if not _hex(x):
				return "%s needs six hex digits" % [key]
		elif key == "colors" and kind == "alien":
			if not x is Array or x.size() != 4 or not x.all(_hex):
				return "colors needs four six-digit hex strings"
		elif key == "attachments" and kind == "creature":
			if not _attachments(x):
				return "Invalid creature attachments"
		else:
			return "Unknown %s override %s" % [kind,key]
	return ""


static func overrides(spec: Dictionary) -> Dictionary:
	var props: Dictionary = spec.get("overrides",{}).duplicate(true)
	var info := options(spec.kind)
	for key in props:
		if key in info.choices:
			var index := _choice(props[key],info.choices[key])
			props[key] = info.choices[key][index] if spec.kind == "character" else index
		elif key in info.hex_colors and spec.kind != "character":
			props[key] = Color(props[key])
		elif key == "attachments":
			props[key] = Animal.sanitize_attachments(props[key])
	return props
