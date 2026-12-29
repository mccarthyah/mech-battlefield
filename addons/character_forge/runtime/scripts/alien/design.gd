extends RefCounted
## Flat, JSON-safe state shared by the generator, history and preset files.
const FORMS := ["Bipedal", "Insectoid", "Quadruped", "Serpentine"]
const HEADS := ["Lance", "Hammer", "Crowned", "Shovel"]
const CRESTS := ["Smooth", "Quills", "Scythes", "Fan"]
const PALETTES := {
	"Abyss": ["273338", "527673", "c3bc92", "63ffce"],
	"Oxide": ["432c32", "9b4734", "ddad75", "ffbd59"],
	"Basalt": ["282538", "544d69", "a99790", "f5905d"],
	"Salt flat": ["493b3b", "b8a790", "ede0bf", "42dbe1"],
	"Reef": ["212c45", "355b82", "b89478", "ff8368"],
	"Mire": ["333524", "78804a", "c2ae76", "cfff67"]
}
const PARTS := ["Hide", "Carapace", "Bone", "Luminous tissue"]
const LIMITS := {"scale": [0.65, 1.45], "mass": [0.72, 1.34], "reach": [0.78, 1.26],
	"skull": [0.76, 1.26], "spines": [0.35, 1.65], "tail": [0.65, 1.4]}
const DEFAULT := {"form": 0, "head": 2, "crest": 2, "pairs": 2, "scale": 1.0, "mass": 1.0,
	"reach": 1.0, "skull": 1.0, "spines": 1.0, "tail": 1.0, "seed": -1,
	"colors": PALETTES.Abyss}
const COUNTS := {"form": 4, "head": 4, "crest": 4, "pairs": 4}
const PRESETS := {
	"Rift sentinel": {},
	"Glass mantis": {"form": 1, "head": 1, "crest": 1, "pairs": 3, "colors": PALETTES["Salt flat"]},
	"Ember hound": {"form": 2, "head": 0, "crest": 2, "mass": 1.12, "colors": PALETTES.Oxide},
	"Tidal oracle": {"form": 3, "head": 2, "crest": 3, "pairs": 1, "colors": PALETTES.Reef},
	"Burrow king": {"form": 2, "head": 3, "crest": 1, "pairs": 0, "mass": 1.3, "reach": 0.81, "colors": PALETTES.Mire},
	"Night stalker": {"form": 0, "head": 0, "crest": 0, "scale": 1.18, "mass": 0.75, "reach": 1.22, "colors": PALETTES.Basalt}
}


static func preset(index: int) -> Dictionary:
	var v := DEFAULT.duplicate(true)
	v.merge(PRESETS.values()[index].duplicate(true), true)
	return v


static func generate(number: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var v := DEFAULT.duplicate(true)
	for key in COUNTS:
		v[key] = rng.randi_range(0, COUNTS[key] - 1)
	v.form = number % FORMS.size()
	for key in LIMITS:
		v[key] = snappedf(rng.randf_range(LIMITS[key][0], LIMITS[key][1]), 0.01)
	var palette: Array = PALETTES.values()[rng.randi_range(0, PALETTES.size()-1)]
	var hue := rng.randf_range(-0.08, 0.08)
	for i in palette.size():
		var c := Color(palette[i])
		v.colors[i] = Color.from_hsv(fposmod(c.h + hue, 1.0), c.s, c.v).to_html(false)
	v.seed = number
	return v


static func parse(data: Variant) -> Dictionary:
	if not data is Dictionary:
		return {}
	var v := DEFAULT.duplicate(true)
	for key in v:
		var x: Variant = data.get(key)
		if key == "colors":
			if not x is Array or x.size() != 4:
				return {}
			for c in x:
				if not c is String or c.length() != 6 or not Color.html_is_valid(c):
					return {}
			v.colors = x.duplicate()
		elif (x is int or x is float) and is_finite(x):
			if key in LIMITS:
				v[key] = snappedf(clampf(x, LIMITS[key][0], LIMITS[key][1]), 0.01)
			elif key in COUNTS:
				v[key] = clampi(int(x), 0, COUNTS[key] - 1)
			else:
				v.seed = clampi(int(x), -1, 2147483647)
		else:
			return {}
	return v

