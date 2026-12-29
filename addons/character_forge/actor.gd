@tool
extends CharacterBody3D
## The scene stores a recipe and collider. Runtime visuals are unowned children
## so saving the scene never serializes a second copy of the rig.
const Catalog = preload("catalog.gd")
const Human = preload("res://addons/character_forge/runtime/scripts/character.gd")
const Looks = preload("res://addons/character_forge/runtime/scripts/character_looks.gd")
const Robot = preload("res://addons/character_forge/runtime/scripts/mech/mech.gd")
const Beast = preload("res://addons/character_forge/runtime/scripts/creature/quadruped.gd")
const Visitor = preload("res://addons/character_forge/runtime/scripts/alien/alien.gd")

signal health_changed(current: float)
signal defeated

@export var recipe: Dictionary = {}
var model: Node3D
var role: String
var health: float
var speed: float
var appearance: Dictionary
var _clip := ""
var _clock := 0.0
var _base := "Idle"


func _ready() -> void:
	set_process(false)
	if Engine.is_editor_hint():
		return
	var reason := Catalog.validate(recipe)
	if not reason.is_empty():
		push_error("Invalid character %s. %s" % [name,reason])
		return
	role = recipe.get("role","npc")
	add_to_group("forge_" + role)
	var defaults := {}
	if role == "enemy" and recipe.kind == "character":
		defaults = Catalog.Gear.ENEMY_KITS.get(recipe.get("preset", "").to_lower(), {})
	health = recipe.get("health", defaults.get("health", 100.0))
	speed = recipe.get("speed", defaults.get("speed", 4.0))
	appearance = resolve(recipe)
	match recipe.kind:
		"character":
			model = Human.new()
			model.set_params(Catalog.Human.parse(appearance))
		"mech": model = Robot.new()
		"creature": model = Beast.new()
		"alien": model = Visitor.new()
	model.name = "Visual"
	add_child(model)
	match recipe.kind:
		"mech","creature":
			model.rebuild(appearance)
		"alien":
			model.build(appearance)
			set_process(true)
	if recipe.kind == "mech":
		set_form(recipe.get("form","mech"))
	else:
		play("idle")


## Resolve a validated recipe with a local RNG and no studio or global state.
static func resolve(spec: Dictionary) -> Dictionary:
	var seeded := spec.has("seed")
	var number := int(spec.get("seed",0))
	var index := Catalog.presets(spec.kind).find(spec.get("preset",""))
	var props := Catalog.overrides(spec)
	var result := {}
	match spec.kind:
		"character":
			var p := Catalog.Human.new()
			if seeded:
				var rng := RandomNumberGenerator.new()
				rng.seed = number
				p = Looks.generate(rng,"stylized")
			elif index > 0:
				p.body_style = "natural"
				if index >= 2:
					Looks.equip(p,spec.preset.to_lower())
			result = p.to_dict()
		"mech":
			var robot := Catalog.Machine.new()
			if seeded:
				robot.randomize_look(number)
			elif index >= 0:
				robot.apply_preset(index)
			result = robot.values
		"creature":
			var animal := Catalog.Animal.new()
			if seeded:
				animal.randomize_design(number)
			elif index >= 0:
				animal.apply_preset(index)
			result = animal.values
		"alien":
			result = Catalog.Alien.generate(number) if seeded else Catalog.Alien.preset(maxi(0,index))
	result.merge(props,true)
	return result


static func actions(kind: String, design: Dictionary) -> Dictionary:
	var aliases := {"idle":"Idle","move":"Walk","attack":"Attack"}
	match kind:
		"character": aliases = {"idle":"idle","move":"walk","attack":"jab"}
		"mech": aliases.attack = "Shoot" if design.gun else "Punch"
		"alien":
			aliases.move = "Travel"
			aliases.attack = "Strike"
		"creature":
			aliases.move = {6:"Slither",7:"Swim"}.get(design.archetype,"Walk")
	return aliases


func clips() -> Array:
	match recipe.kind:
		"character": return Human.Motion.DURATIONS.keys()
		"creature": return Catalog.Animal.clips_for(appearance.archetype)
		"mech": return Robot.CLIPS.duplicate()
		"alien": return Visitor.CLIPS.keys()
	return []


## Common actions plus the exact native clip names returned by clips().
func play(action: String) -> bool:
	if not model:
		return false
	var aliases := actions(recipe.kind, appearance)
	var clip: String = aliases.get(action,action)
	if clip not in clips():
		return false
	match recipe.kind:
		"character": return model.play_animation(clip)
		"mech","creature": model.play_motion(clip)
		"alien":
			_clock = 0
			_clip = clip
			if clip != "Strike":
				_base = clip
			model.pose(clip,0.0)
	return true


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not model or _clip.is_empty():
		return
	_clock += delta
	if _clock >= Visitor.CLIPS[_clip]:
		_clock = fmod(_clock,Visitor.CLIPS[_clip])
		_clip = _base
	model.pose(_clip,_clock)


func set_form(form: String) -> bool:
	if not model or recipe.kind != "mech":
		return false
	match form:
		"mech": play("idle")
		"vehicle": model.sample_export_pose(Robot.Conversion.CLIP,0.0)
		"spaceship": model.sample_export_pose(Robot.Conversion.CLIP,Robot.Conversion.DURATION)
		_: return false
	return true


func take_damage(amount: float) -> void:
	if not is_finite(amount) or amount <= 0 or health <= 0:
		return
	health = maxf(0,health-amount)
	health_changed.emit(health)
	if health == 0:
		defeated.emit()
