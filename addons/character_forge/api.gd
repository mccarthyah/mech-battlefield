@tool
extends RefCounted
## Public entry point for editor tools, agents and game scripts.
const SpriteBaker = preload("sprite_baker.gd")
const Actor = preload("actor.gd")
const Catalog = preload("catalog.gd")


static func catalog() -> Dictionary:
	return Catalog.describe()


static func validate(spec: Variant) -> String:
	return Catalog.validate(spec)


static func create(spec: Dictionary) -> Actor:
	var reason := validate(spec)
	if not reason.is_empty():
		push_error(reason)
		return null
	var actor := Actor.new()
	actor.name = spec.id
	actor.recipe = spec.duplicate(true)
	var collider := CollisionShape3D.new()
	collider.name = "Collider"
	var capsule := CapsuleShape3D.new()
	var defaults: Array = Catalog.CAPSULES[spec.kind]
	capsule.radius = spec.get("radius",defaults[0])
	capsule.height = spec.get("height",defaults[1])
	collider.shape = capsule
	collider.position.y = capsule.height*0.5
	actor.add_child(collider)
	collider.owner = actor
	return actor


static func spawn(parent: Node3D, spec: Dictionary, at := Vector3.ZERO) -> Actor:
	var actor := create(spec)
	if actor:
		actor.position = at
		parent.add_child(actor,true)
	return actor


static func save_scene(spec: Dictionary, path: String, overwrite := false) -> Error:
	if path.get_extension() != "tscn" or not validate(spec).is_empty():
		return ERR_INVALID_PARAMETER
	if not overwrite and FileAccess.file_exists(path):
		return ERR_ALREADY_EXISTS
	var actor := create(spec)
	var packed := PackedScene.new()
	var result := packed.pack(actor)
	actor.free()
	if result != OK:
		return result
	return ResourceSaver.save(packed,path)
