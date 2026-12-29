class_name ForgeMechParams
extends RefCounted
## Plain-data container for every tweak the mech creator exposes.
##
## One [Dictionary] of values drives the builder. The class also owns the
## colourways, presets, randomizer and JSON save/load so the studio, the
## randomizer and persistence share one source of truth.

const SLOTS: Array[String] = ["A", "B", "C"]

## Colour roles of the reference model (see mech.gd ROLE_REFERENCE).
const COLOUR_ROLES: Array[String] = ["blue", "yellow", "white", "dark", "steel", "light", "gold", "black", "glow"]

## Stable default look: the reference GLB's own palette, all optional parts on.
## Keep this in sync with [method reset].
const DEFAULTS := {
	"height": 1.0,
	"bulk": 1.0,
	"armor_scale": 1.0,
	"chassis": 0,
	"running_gear": 0,
	"front_end": 0,
	"roof": 0,
	"wings": 0,
	"nose": 0,
	"engines": 0,
	"cab": 0,
	"sensor": 0,
	"breastplate": 0,
	"blue": Color("3979b6"),
	"yellow": Color("eeb23c"),
	"white": Color("d8dce0"),
	"dark": Color("263346"),
	"steel": Color("9ba4ac"),
	"light": Color("609bd0"),
	"gold": Color("b77b20"),
	"black": Color("151d28"),
	"glow": Color("ffda65"),
	"missiles": 1,
	"gun": 1,
	"hazard": 1,
	"exhaust": 1,
	"ears": 1,
	"visor": 0,
	"shoulder_armor": 1,
	"knee_plates": 1,
	"flank_plates": 1,
	"bolts": 1,
	"seed": -1,
}

const VEHICLE_KEYS := ["running_gear", "front_end", "roof"]
const SHIP_KEYS := ["wings", "nose", "engines"]

const STYLE_OPTIONS := {
	"running_gear": ["Road wheels", "Oversized off-road wheels", "Six-wheel drive", "Armoured tracks"],
	"front_end": ["Sport bumper", "Brush guard", "Plough blade"],
	"roof": ["Low canopy", "Rally lights", "Twin turret"],
	"wings": ["Delta", "Forward sweep", "Gull wings", "Split wings"],
	"nose": ["Needle", "Twin prongs", "Armoured prow"],
	"engines": ["Twin drives", "Wing pods", "Quad boosters"],
	"chassis": ["Biped", "Reverse joint", "Quad walker", "Hex walker", "Tracks"],
	"cab": ["Helmet", "Panoramic cockpit", "Cyclops sensor"],
	"sensor": ["Standard helmet", "Recon antenna", "Twin aerials", "Armoured brow"],
	"breastplate": ["Plain chest", "Cooling vents", "Reactor core"],
	"missiles": ["No missile pods", "Shoulder missile pods", "Raised missile rack"],
	"gun": ["No cannon", "Right-arm cannon", "Twin-barrel cannon"],
	"hazard": ["No hazard stripes", "Forearm hazard stripes"],
	"exhaust": ["No back exhaust", "Back exhaust"],
	"ears": ["No ear fins", "Ear fins"],
	"visor": ["Glowing visor", "Dark visor"],
	"shoulder_armor": ["Bare shoulders", "Shoulder armour"],
	"knee_plates": ["Bare knees", "Knee shields"],
	"flank_plates": ["No flank plates", "Flank plates"],
	"bolts": ["Smooth plating", "Bolted plating"],
}

## Slider bounds (shared by UI + randomize).
const RANGES := {
	"height": [0.88, 1.22],
	"bulk": [0.75, 1.4],
	"armor_scale": [0.80, 1.32],
}

## Complete colour sets. Each is a coherent paint scheme for the same model.
const COLOURWAYS := {
	"Industrial": {
		"blue": Color("3979b6"), "yellow": Color("eeb23c"), "white": Color("d8dce0"), "dark": Color("263346"),
		"steel": Color("9ba4ac"), "light": Color("609bd0"), "gold": Color("b77b20"), "black": Color("151d28"),
		"glow": Color("ffda65"),
	},
	"Hazard Red": {
		"blue": Color("c8322b"), "yellow": Color("f2c230"), "white": Color("e4e6ea"), "dark": Color("2b2b30"),
		"steel": Color("9ba4ac"), "light": Color("e8604a"), "gold": Color("c9892b"), "black": Color("151d28"),
		"glow": Color("ffd27a"),
	},
	"Stealth": {
		"blue": Color("3a4150"), "yellow": Color("e8772e"), "white": Color("9aa2ae"), "dark": Color("15181e"),
		"steel": Color("8a929c"), "light": Color("5f6b80"), "gold": Color("a56a2a"), "black": Color("0b0d11"),
		"glow": Color("ff8a3d"),
	},
	"Arctic": {
		"blue": Color("e6eef5"), "yellow": Color("2b6cb0"), "white": Color("9db4c8"), "dark": Color("2c3e50"),
		"steel": Color("b4bec8"), "light": Color("7ab8e6"), "gold": Color("c0c8d0"), "black": Color("1b2430"),
		"glow": Color("7fe7ff"),
	},
	"Desert": {
		"blue": Color("b5835a"), "yellow": Color("e0a84a"), "white": Color("e8dcc2"), "dark": Color("4a3b2c"),
		"steel": Color("8f877b"), "light": Color("d4b483"), "gold": Color("a0702f"), "black": Color("221a12"),
		"glow": Color("ffb347"),
	},
	"Forest": {
		"blue": Color("3f6b3a"), "yellow": Color("c9b04a"), "white": Color("cfd6c0"), "dark": Color("22301f"),
		"steel": Color("7d8577"), "light": Color("7ea46a"), "gold": Color("9c7a2e"), "black": Color("141c12"),
		"glow": Color("c8ff5a"),
	},
	"Violet": {
		"blue": Color("6a4fa3"), "yellow": Color("e6c24a"), "white": Color("d9d4e6"), "dark": Color("241c36"),
		"steel": Color("9a96ab"), "light": Color("a18ad6"), "gold": Color("b89a40"), "black": Color("17121f"),
		"glow": Color("ff7ad9"),
	},
}

var values: Dictionary = DEFAULTS.duplicate(true)

## Curated starting points for the Presets page.
const DESIGN_COUNT := 9
const PRESETS := [
	{"name": "Guardian", "colourway": "Industrial", "bulk": 1.08, "armor_scale": 1.14,
		"sensor": 3, "breastplate": 2, "missiles": 0, "gun": 0},
	{"name": "Striker", "colourway": "Hazard Red", "height": 1.08, "bulk": 0.97,
		"armor_scale": 0.92, "sensor": 2, "breastplate": 1, "missiles": 0, "bolts": 0},
	{"name": "Recon", "colourway": "Stealth", "height": 1.04, "bulk": 0.84,
		"armor_scale": 0.84, "sensor": 1, "breastplate": 1, "missiles": 0, "gun": 0,
		"shoulder_armor": 0, "knee_plates": 0, "exhaust": 0, "hazard": 0, "bolts": 0},
	{"name": "Brute", "colourway": "Desert", "height": 1.06, "bulk": 1.24,
		"armor_scale": 1.28, "sensor": 3, "breastplate": 1, "missiles": 2, "gun": 2},
	{"name": "Kestrel", "colourway": "Arctic", "height": 1.15, "bulk": 0.89,
		"chassis": 1, "cab": 2, "breastplate": 1, "missiles": 0, "sensor": 2, "exhaust": 0},
	{"name": "Crab", "colourway": "Forest", "height": 0.97, "bulk": 1.12, "chassis": 2,
		"cab": 1, "missiles": 2, "gun": 0, "breastplate": 2, "exhaust": 0, "armor_scale": 1.1},
	{"name": "Widow", "colourway": "Stealth", "height": 0.93, "bulk": 1.04, "chassis": 3,
		"cab": 2, "sensor": 1, "missiles": 0, "shoulder_armor": 0, "breastplate": 1, "bolts": 0},
	{"name": "Siege", "colourway": "Desert", "bulk": 1.18, "chassis": 4, "cab": 1,
		"gun": 2, "missiles": 2, "breastplate": 1, "armor_scale": 1.19},
	{"name": "Mantis", "colourway": "Violet", "chassis": 1, "bulk": 0.93, "height": 1.1,
		"sensor": 1, "missiles": 0, "breastplate": 2, "gun": 0, "shoulder_armor": 0, "exhaust": 0},
	{"name": "Industrial (reference)", "colourway": "Industrial"},
	{"name": "Hazard Red", "colourway": "Hazard Red"},
	{"name": "Stealth", "colourway": "Stealth"},
	{"name": "Arctic", "colourway": "Arctic"},
	{"name": "Desert", "colourway": "Desert"},
	{"name": "Forest", "colourway": "Forest"},
	{"name": "Violet", "colourway": "Violet"},
	{"name": "Stripped", "colourway": "Industrial",
		"missiles": 0, "gun": 0, "hazard": 0, "exhaust": 0, "ears": 0},
]


func reset() -> void:
	values = DEFAULTS.duplicate(true)


## Build a fully-populated copy from a partial dictionary, filling any missing
## keys with defaults so older saves and cross-version presets stay valid.
## Unknown keys and unusable values are dropped; numbers are kept in range.
func from_dict(data: Dictionary) -> void:
	values = DEFAULTS.duplicate(true)
	for key in data:
		var value = data[key]
		if not DEFAULTS.has(key):
			continue
		if key in COLOUR_ROLES and value is Color:
			values[key] = value
		elif key in COLOUR_ROLES and value is Array:
			if value.size() == 4 and value.all(_is_number):
				values[key] = Color(value[0], value[1], value[2], value[3])
		elif key in COLOUR_ROLES and value is String:
			# Earlier slots stored Godot's "(r, g, b, a)" colour strings.
			if value.begins_with("("):
				var rgba: PackedFloat64Array = value.trim_prefix("(").trim_suffix(")").split_floats(",")
				if rgba.size() == 4:
					values[key] = Color(rgba[0], rgba[1], rgba[2], rgba[3])
			else:
				values[key] = Color.from_string(value, DEFAULTS[key])
		elif not _is_number(value):
			continue
		elif RANGES.has(key):
			values[key] = clampf(value, RANGES[key][0], RANGES[key][1])
		elif STYLE_OPTIONS.has(key):
			values[key] = clampi(int(value), 0, STYLE_OPTIONS[key].size() - 1)
		elif key == "seed":
			values[key] = maxi(int(value), -1)


static func _is_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value)


func to_dict() -> Dictionary:
	return values.duplicate(true)


## Start with a complete design, then vary its equipment and finish.
func randomize_look(seed_value: int = -1) -> void:
	var rng := RandomNumberGenerator.new()
	if seed_value < 0:
		rng.randomize()
		seed_value = rng.randi()
	rng.seed = seed_value
	var design := rng.randi_range(0, DESIGN_COUNT - 1)
	apply_preset(design)
	values.seed = seed_value
	for key in RANGES:
		var variation := 0.06 if key == "height" else 0.08
		var amount: float = values[key] + rng.randf_range(-variation, variation)
		values[key] = clampf(snappedf(amount, 0.01), RANGES[key][0], RANGES[key][1])
	var names := COLOURWAYS.keys()
	var base: Dictionary = COLOURWAYS[names[rng.randi_range(0, names.size() - 1)]]
	var shift := rng.randf_range(-0.065, 0.065)
	for role in COLOUR_ROLES:
		values[role] = _jitter(base[role], rng, shift)
	# Mix upper bodies and bases as well as varying the named designs.
	if rng.randf() < 0.45:
		values.chassis = rng.randi_range(0, STYLE_OPTIONS.chassis.size() - 1)
	for key in ["cab", "sensor", "breastplate", "gun", "ears", "hazard", "bolts", "exhaust", "knee_plates", "flank_plates"]:
		if rng.randf() < 0.35:
			values[key] = rng.randi_range(0, STYLE_OPTIONS[key].size() - 1)
	if PRESETS[design].name in ["Guardian", "Striker"]:
		values.missiles = rng.randi_range(0, 2)
	values.visor = int(rng.randf() < 0.12)
	# Draw these last to preserve the original mech and paint for a given seed.
	for key in VEHICLE_KEYS + SHIP_KEYS:
		values[key] = rng.randi_range(0, STYLE_OPTIONS[key].size() - 1)


func reroll_form(vehicle: bool) -> void:
	var keys := VEHICLE_KEYS if vehicle else SHIP_KEYS
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for key in keys:
		var count: int = STYLE_OPTIONS[key].size()
		# Always change the primary silhouette on a single-form roll.
		var step := rng.randi_range(1 if key == keys[0] else 0, count - 1)
		values[key] = (int(values[key]) + step) % count
	# A customised build is saved in a slot, not reproduced by the old seed.
	values.seed = -1


func _jitter(color: Color, rng: RandomNumberGenerator, shift: float) -> Color:
	var hue := fposmod(color.h + shift, 1.0)
	var sat := clampf(color.s + rng.randf_range(-0.05, 0.05), 0.0, 1.0)
	var val := clampf(color.v + rng.randf_range(-0.06, 0.06), 0.0, 1.0)
	return Color.from_hsv(hue, sat, val)


## Apply a curated preset: its colourway, plus any loadout overrides it lists.
func apply_preset(index: int) -> void:
	if index < 0 or index >= PRESETS.size():
		return
	reset()
	var preset: Dictionary = PRESETS[index]
	var colourway: Dictionary = COLOURWAYS[preset.colourway]
	for role in colourway:
		values[role] = colourway[role]
	for key in preset:
		if key == "name" or key == "colourway":
			continue
		values[key] = preset[key]


## --- Persistence ----------------------------------------------------------

static func slot_path(slot: String) -> String:
	return "user://mech_presets/slot_%s.json" % slot


static func exists(slot: String) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func save_slot(slot: String) -> bool:
	var root := DirAccess.open("user://")
	if root == null:
		return false
	if not root.dir_exists("mech_presets"):
		if root.make_dir("mech_presets") != OK:
			return false
	var file := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if file == null:
		return false
	var data := to_dict()
	for role in COLOUR_ROLES:
		var color: Color = values[role]
		data[role] = [color.r, color.g, color.b, color.a]
	file.store_string(JSON.stringify(data, "", true, true))
	file.close()
	return true


func load_slot(slot: String) -> bool:
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return false
	from_dict(json.data)
	return true


## Remove a saved slot, returning the mech to its default state.
func delete_slot(slot: String) -> bool:
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK
