extends SceneTree
## Run with godot --headless --script res://addons/character_forge/generate.gd -- ...
const Forge = preload("api.gd")


func _initialize() -> void:
	_run.call_deferred()


func _fail(reason: String) -> void:
	printerr(JSON.stringify({"ok":false,"error":reason}))
	quit(1)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 1 and args[0] == "--catalog":
		print(JSON.stringify(Forge.catalog()))
		quit()
		return
	var sprites := args.size() == 4 and args[2] == "--sprites"
	if not sprites and (args.size() < 2 or args.size() > 3 or (args.size() == 3 and args[2] != "--force")):
		_fail("Use --catalog or <roster.json> <res://directory | --check> [--force | --sprites options.json]")
		return
	var file := FileAccess.open(args[0],FileAccess.READ)
	if not file:
		_fail("Could not open " + args[0])
		return
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		_fail("Line %d. %s" % [json.get_error_line(),json.get_error_message()])
		return
	var roster: Array = json.data if json.data is Array else [json.data]
	if roster.is_empty():
		_fail("Empty roster")
		return
	var check := args[1] == "--check"
	var force := args.size() == 3
	var folder := args[1]
	var settings := {}
	if sprites:
		var options := JSON.new()
		if not FileAccess.file_exists(args[3]) or options.parse(FileAccess.get_file_as_string(args[3])) != OK or not options.data is Dictionary:
			_fail("Expected a JSON sprite options object")
			return
		settings = options.data
		var problem := Forge.SpriteBaker.validate_options(settings)
		if not problem.is_empty():
			_fail(problem)
			return
		if DisplayServer.get_name() == "headless" and not check:
			_fail("Rendering requires a graphics driver. Omit --headless.")
			return
	if not check and (not (folder.begins_with("res://") or folder.begins_with("user://")) or ".." in folder):
		_fail("Use a res:// or user:// output folder")
		return
	var paths := []
	var ids := {}
	for i in roster.size():
		var reason := Forge.validate(roster[i])
		if not reason.is_empty():
			_fail("Actor %d. %s" % [i,reason])
			return
		var id: String = roster[i].id
		if ids.has(id.to_lower()):
			_fail("Duplicate actor ID " + id)
			return
		ids[id.to_lower()] = true
		if sprites:
			reason = Forge.SpriteBaker.check_recipe(roster[i],settings)
			if not reason.is_empty():
				_fail(id + ". " + reason)
				return
		var path := folder.path_join(id + (".zip" if sprites else ".tscn"))
		if not check and not force and FileAccess.file_exists(path):
			_fail("Already exists " + path)
			return
		paths.append(path)
	if not check:
		var err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		if err != OK:
			_fail(error_string(err))
			return
		for i in roster.size():
			if sprites:
				var job := Forge.SpriteBaker.new()
				root.add_child(job)
				err = await job.bake_recipe(roster[i],paths[i],settings)
				job.free()
			else:
				err = Forge.save_scene(roster[i],paths[i],force)
			if err != OK:
				_fail("Writing %s failed. %s" % [paths[i],error_string(err)])
				return
	print(JSON.stringify({"ok":true,"count":roster.size(),"files":[] if check else paths}))
	quit()
