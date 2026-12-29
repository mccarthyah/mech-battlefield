extends RefCounted
## Stable IDs are stored in presets. Labels may be renamed independently.

const HATS := {
	"none": "No hat", "cap": "Baseball cap",
	"knight": "Knight helm", "horned": "Horned helm", "valkyrie": "Winged helm",
	"samurai": "Samurai helm", "orbit": "Space helmet", "sentinel": "Sentinel helm",
	"royal": "Royal crown", "sun": "Sun crown", "ice": "Frost crown",
	"laurel": "Laurel wreath", "tiara": "Jewel tiara",
	"wizard": "Star wizard", "witch": "Crooked witch", "dragon": "Dragon hood",
	"toadstool": "Mushroom cap", "jester": "Jester bells",
	"pirate": "Pirate tricorn", "ranger": "Feathered ranger",
	"topper": "Top hat", "beanie": "Pom-pom hat", "western": "Cowboy hat",
	"runner": "Runner mask", "trooper": "Trooper helm", "breacher": "Blast helm",
	"warden": "Warden helm", "titan": "Titan helm"
}
const ARMOR := {"none": "No armor", "recon": "Recon vest", "siege": "Siege armor",
	"runner": "Runner harness", "trooper": "Trooper vest", "breacher": "Breacher rig",
	"warden": "Warden plates", "titan": "Titan shell"}

## In threat order. Health and speed are defaults for enemy presets in Character Forge.
const ENEMY_KITS := {
	"runner": {"health": 60, "speed": 6.2, "uniform": "vector", "fabric": "1a303d", "legs": "202938", "plate": "169c98", "light": "60ffcf"},
	"trooper": {"health": 100, "speed": 4.5, "uniform": "patrol", "fabric": "514638", "legs": "373535", "plate": "c09b61", "light": "70bcff"},
	"breacher": {"health": 155, "speed": 3.6, "uniform": "patrol", "fabric": "363b45", "legs": "2c303a", "plate": "db5d22", "light": "ffe782"},
	"warden": {"health": 235, "speed": 3.0, "uniform": "vector", "fabric": "363050", "legs": "292345", "plate": "aab0ce", "light": "973aff"},
	"titan": {"health": 360, "speed": 2.3, "uniform": "patrol", "fabric": "322733", "legs": "232730", "plate": "962835", "light": "ff5e34"}
}
const OUTFITS := {
	"hoodie": "Classic hoodie", "patrol": "Patrol uniform", "vector": "Vector suit",
	"astral": "Astral robe", "monk": "Monk robe", "oracle": "Oracle robe",
	"scholar": "Scholar robe", "ember": "Ember robe",
	"ball": "Ball gown", "garden": "Garden dress", "sailor": "Sailor dress",
	"ballet": "Ballet dress", "winter": "Winter gown",
	"aviator": "Flight jacket", "denim": "Denim jacket", "varsity": "Varsity jacket",
	"trench": "Trench coat", "biker": "Moto jacket",
	"paladin": "Paladin armour", "forester": "Forest tunic", "captain": "Captain coat",
	"alchemist": "Alchemist apron", "bard": "Bard doublet"
}
const CAPES := {
	"none": "No cape", "regal": "Royal mantle", "scout": "Scout cape",
	"night": "Batwing cloak", "star": "Starfall cape", "petal": "Petal cape"
}
const FOOTWEAR := {
	"sneakers": "Sneakers", "high_tops": "High-tops", "runners": "Track shoes",
	"mag": "Mag boots", "hiking": "Hiking boots", "pirate": "Pirate boots", "snow": "Snow boots",
	"armour": "Sabatons", "elf": "Elf shoes", "sandals": "Sandals",
	"loafers": "Loafers", "royal": "Royal slippers"
}
const GLOVES := {
	"none": "Bare hands", "leather": "Leather gloves", "fingerless": "Fingerless",
	"mittens": "Mittens", "boxing": "Boxing gloves", "armour": "Gauntlets",
	"mage": "Mage gloves", "lace": "Lace gloves", "wraps": "Hand wraps",
	"paws": "Bear paws", "space": "Space gloves", "pulse": "Pulse gloves"
}
const FACIAL_HAIR := {
	"none": "Clean shaven", "chevron": "Chevron", "handlebar": "Handlebar",
	"horseshoe": "Horseshoe", "chops": "Sideburns", "goatee": "Goatee",
	"van_dyke": "Van Dyke", "trimmed": "Short beard", "full": "Full beard",
	"braids": "Braided beard", "wizard": "Wizard beard"
}
const ROBES := ["astral", "monk", "oracle", "scholar", "ember"]
const DRESSES := ["ball", "garden", "sailor", "ballet", "winter"]


static func has_skirt(id: String) -> bool:
	return id in ROBES or id in DRESSES


## Extra clearance in head radii above the usual hair silhouette.
static func clearance(id: String) -> float:
	match id:
		"wizard", "witch": return 1.22
		"jester", "topper", "sun", "royal", "ice", "knight": return 0.78
		"horned", "valkyrie", "dragon", "samurai", "beanie", "ranger", "pirate", "toadstool": return 0.5
		"western", "tiara", "laurel", "runner", "trooper", "breacher", "titan": return 0.25
		"warden": return 0.42
	return 0.0
