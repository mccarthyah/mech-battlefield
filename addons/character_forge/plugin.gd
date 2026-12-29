@tool
extends EditorPlugin
## Keep editor creation lightweight. The rig is built only when the scene runs.
var forge: GDScript
const MENU := "Character Forge"
var panel: ConfirmationDialog
var kind: OptionButton
var preset: OptionButton
var role: OptionButton
var actor_id: LineEdit
var seed_box: LineEdit
var error: Label
var save: EditorFileDialog


func _enter_tree() -> void:
	add_tool_menu_item(MENU,_open)


func _build_dialog() -> void:
	# Plugins enter the tree before the first GLB import. Load the runtime on demand.
	forge = load("res://addons/character_forge/api.gd")
	kind = OptionButton.new()
	preset = OptionButton.new()
	role = OptionButton.new()
	actor_id = LineEdit.new()
	seed_box = LineEdit.new()
	error = Label.new()
	panel = ConfirmationDialog.new()
	panel.title = MENU
	panel.get_ok_button().text = "Save actor sceneâ€¦"
	panel.dialog_hide_on_ok = false
	EditorInterface.get_base_control().add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",8)
	panel.add_child(stack)
	for name in forge.Catalog.KINDS:
		kind.add_item(name.capitalize())
	for name in forge.Catalog.ROLES:
		role.add_item(name.capitalize())
	role.select(2)
	actor_id.text = "Scout"
	seed_box.placeholder_text = "Optional seed, replaces preset"
	for pair in [["Actor ID",actor_id],["Generator",kind],["Role",role],["Preset",preset],["Seed",seed_box]]:
		var row := HBoxContainer.new()
		stack.add_child(row)
		var label := Label.new()
		label.text = pair[0]
		label.custom_minimum_size.x = 110
		row.add_child(label)
		pair[1].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(pair[1])
	var hint := Label.new()
	hint.text = "The model appears when the scene runs."
	stack.add_child(hint)
	error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(error)
	kind.item_selected.connect(_presets)
	seed_box.text_changed.connect(func(text): preset.disabled = not text.is_empty())
	_presets(0)
	save = EditorFileDialog.new()
	save.access = EditorFileDialog.ACCESS_RESOURCES
	save.file_mode = EditorFileDialog.FILE_MODE_SAVE_FILE
	save.add_filter("*.tscn","Godot actor scene")
	panel.add_child(save)
	save.file_selected.connect(_save)
	panel.confirmed.connect(_choose_path)



func _open() -> void:
	if not panel:
		_build_dialog()
	error.text = ""
	panel.popup_centered(Vector2i(490,310))


func _presets(index: int) -> void:
	preset.clear()
	for title in forge.Catalog.presets(forge.Catalog.KINDS[index]):
		preset.add_item(title)


func _spec() -> Dictionary:
	var spec := {"id":actor_id.text,"kind":forge.Catalog.KINDS[kind.selected],
		"role":forge.Catalog.ROLES[role.selected]}
	if seed_box.text.is_empty():
		spec.preset = preset.get_item_text(preset.selected)
	else:
		spec.seed = seed_box.text.to_int() if seed_box.text.is_valid_int() else -1
	return spec


func _choose_path() -> void:
	error.text = forge.validate(_spec())
	if error.text.is_empty():
		save.current_file = actor_id.text+".tscn"
		save.popup_centered_ratio(0.65)


func _save(path: String) -> void:
	var result: Error = forge.save_scene(_spec(),path,true)
	if result == OK:
		EditorInterface.get_resource_filesystem().update_file(path)
		panel.hide()
	else:
		error.text = error_string(result)


func _exit_tree() -> void:
	remove_tool_menu_item(MENU)
	if panel:
		panel.queue_free()

