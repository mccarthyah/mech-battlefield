extends RefCounted
## Shared by the character studio and generator API. Never seed the global RNG.
const Wardrobe = preload("res://addons/character_forge/runtime/scripts/wardrobe_catalog.gd")
const DYES: Array[Color] = [Color("ad2149"), Color("da6b29"), Color("dbac45"), Color("237658"),
	Color("16888d"), Color("334d8f"), Color("6640a7"), Color("232339")]
const LEATHERS: Array[Color] = [Color("202039"), Color("563228"), Color("a65b2f"), Color("ebdcca"),
	Color("ad2149"), Color("237658"), Color("334d8f"), Color("6640a7")]


static func equip(p: ForgeCharacterParams, id: String) -> void:
	p.armor = id
	p.hat = "sentinel"
	p.cape = "none"
	p.gloves = "pulse"
	p.footwear = "mag"
	p.sleeve_length = 1.0
	p.bottom_length = 1.0
	if id in Wardrobe.ENEMY_KITS:
		var kit: Dictionary = Wardrobe.ENEMY_KITS[id]
		p.hat = id
		p.outfit = kit.uniform
		p.top_color = Color(kit.fabric)
		p.bottom_color = Color(kit.legs)
		p.armor_color = Color(kit.plate)
		if id == "runner":
			p.footwear = "runners"
			p.gloves = "fingerless"
		elif id == "trooper":
			p.gloves = "leather"
		elif id in ["breacher", "titan"]:
			p.gloves = "armour"
	else:
		var heavy := id == "siege"
		p.outfit = "vector" if heavy else "patrol"
		p.top_color = Color("303c50") if heavy else Color("536753")
		p.bottom_color = Color("242c38") if heavy else Color("303e38")
		p.armor_color = Color("7894aa") if heavy else Color("657348")
	p.hat_color = p.armor_color
	p.glove_color = p.bottom_color
	p.shoe_color = p.bottom_color


static func _pick(rng: RandomNumberGenerator, items: Array) -> Variant:
	return items[rng.randi_range(0,items.size()-1)]


static func generate(rng: RandomNumberGenerator, style: String) -> ForgeCharacterParams:
	var fresh := ForgeCharacterParams.new()
	fresh.body_style = style
	fresh.height = rng.randf_range(1.55, 1.95)
	fresh.build = rng.randf_range(0.25, 0.85)
	fresh.head_size = rng.randf_range(0.9, 1.12)
	fresh.skin = ForgePalettes.SKIN[rng.randi_range(0, ForgePalettes.SKIN.size() - 1)]
	fresh.hair_style = ForgePalettes.HAIR_STYLES[rng.randi_range(0, ForgePalettes.HAIR_STYLES.size() - 1)]
	fresh.hair_color = ForgePalettes.HAIR[rng.randi_range(0, ForgePalettes.HAIR.size() - 1)]
	for prop in ForgeCharacterParams.FACE_STYLES:
		fresh.set(prop, _pick(rng, ForgeCharacterParams.FACE_STYLES[prop].keys()))
	for prop in ForgeCharacterParams.FACE_RANGES:
		var limits: Vector2 = ForgeCharacterParams.FACE_RANGES[prop]
		var step := 1.0 if prop.ends_with("_tilt") else 0.01
		fresh.set(prop, snappedf(lerpf(limits.x, limits.y, rng.randf_range(0.18, 0.82)), step))
	fresh.eye_color = ForgePalettes.EYES[rng.randi_range(0, ForgePalettes.EYES.size() - 1)]
	var outfit: Array = ForgePalettes.OUTFIT_PAIRS[rng.randi_range(0, ForgePalettes.OUTFIT_PAIRS.size() - 1)]
	fresh.top_color = outfit[0]
	fresh.bottom_color = outfit[1]
	fresh.sleeve_length = rng.randf_range(0.15, 1.0)
	fresh.bottom_length = rng.randf_range(0.55, 1.0)
	fresh.accessory = "glasses" if rng.randf() < 0.22 else "none"
	fresh.hat = _pick(rng, Wardrobe.HATS.keys())
	fresh.outfit = _pick(rng, Wardrobe.OUTFITS.keys())
	fresh.cape = _pick(rng, Wardrobe.CAPES.keys()) if rng.randf() < 0.56 else "none"
	fresh.hat_color = fresh.top_color if rng.randf() < 0.5 else _pick(rng, DYES)
	fresh.cape_color = _pick(rng, DYES)
	fresh.footwear = _pick(rng, Wardrobe.FOOTWEAR.keys())
	fresh.gloves = _pick(rng, Wardrobe.GLOVES.keys()) if rng.randf() < 0.65 else "none"
	fresh.facial_hair = _pick(rng, Wardrobe.FACIAL_HAIR.keys()) if rng.randf() < 0.35 else "none"
	fresh.shoe_color = _pick(rng, LEATHERS)
	fresh.glove_color = fresh.shoe_color if rng.randf() < 0.7 else fresh.top_color
	fresh.beard_color = fresh.hair_color
	return fresh
