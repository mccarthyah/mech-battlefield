extends Node
## Shared orthographic capture for studio designs and validated Forge recipes.
signal progress(completed: int, total: int, clip: String)
const Atlas = preload("atlas.gd")
const Rig = preload("capture_rig.gd")
const Actor = preload("actor.gd")
const DIRECTIONS := Atlas.DIRECTIONS
const DIRECTIONS_16 := Atlas.DIRECTIONS_16
const DIRECTIONS_32 := Atlas.DIRECTIONS_32
const MIN_PIXELS := 16
const MAX_PIXELS := 512
const MAX_SIDE := Atlas.MAX_SIDE
const GRID := Vector2i(4,2)
const PASSES := ["upper","lower","normal","emission","mask","shadow","depth","damaged"]
var cancelled := false
var _view: SubViewport
var _tiles: Array[Rig] = []
var _zip: ZIPPacker
var _meta: Dictionary
var _span: float
var _anchor: Vector2i
var _done: int
var _total: int
var _materials := {}


static func plan_clip(kind: String, clip: String, pixels: int, fps: int, directions: int) -> Dictionary:
	var lengths: Dictionary
	var loop := false
	match kind:
		"character":
			lengths = Actor.Human.Motion.DURATIONS
			loop = clip not in Actor.Human.Motion.ONE_SHOTS
		"alien":
			lengths = Actor.Visitor.CLIPS
			loop = clip != "Strike"
		"mech":
			lengths = Actor.Robot.CLIP_LENGTHS
			loop = clip in Actor.Robot.LOOP_CLIPS
		"creature":
			lengths = Actor.Beast.CLIP_LENGTHS
			if clip == "Idle":
				lengths = {"Idle":TAU}
			loop = clip in ["Idle","Walk","Swim","Slither","Fly","Run","Sprint","Trot","Creep","Glide"]
	return Atlas.layout(clip,lengths.get(clip,0.0),loop,pixels,fps,directions)


static func frame_rect(info: Dictionary, pixels: int, direction: int, frame: int) -> Rect2i:
	return Atlas.frame_rect(info,pixels,direction,frame)


static func sample_time(info: Dictionary, frame: int) -> float:
	return Atlas.sample_time(info,frame)


static func frames_resource(plan: Dictionary, pixels: int, directions := 8) -> String:
	return Atlas.frames_resource(plan,pixels,directions)


static func can_split(kind: String, design: Dictionary) -> bool:
	return kind in ["character","mech"] or (kind == "alien" and int(design.form) < 2)


static func validate_options(options: Dictionary) -> String:
	var limits := {"pixels":[16,512],"pitch":[0,90],"fps":[12,30],"directions":[8,32]}
	for key in options:
		var value: Variant = options[key]
		if key in limits:
			if not (value is int or value is float) or value < limits[key][0] or value > limits[key][1] or value != int(value):
				return "Expected an integer in range for " + key
		elif key in ["actions","passes"]:
			if not value is Array or (key == "actions" and value.is_empty()):
				return "Expected an array for " + key
			var seen := []
			for entry in value:
				if not entry is String or entry in seen or (key == "passes" and entry not in PASSES):
					return "Invalid or duplicate entry in " + key
				seen.append(entry)
		else:
			return "Unknown sprite option " + key
	if int(options.get("fps",12)) not in [12,16,24,30] or int(options.get("directions",16)) not in [8,16,32]:
		return "Unsupported frame rate or direction count"
	return ""


static func check_recipe(spec: Dictionary, options: Dictionary) -> String:
	var reason := Actor.Catalog.validate(spec)
	if not reason.is_empty():
		return reason
	reason = validate_options(options)
	if not reason.is_empty():
		return reason
	if spec.get("form","mech") != "mech":
		return "Use the mech form with the transformation clip for vehicles or ships"
	var design := Actor.resolve(spec)
	for layer in options.get("passes",[]):
		if layer in ["upper","lower"] and not can_split(spec.kind,design):
			return "This body plan needs full-body sprites"
	var aliases := Actor.actions(spec.kind,design)
	var used := []
	for action in options.get("actions",["idle","move","attack"]):
		var clip: String = aliases.get(action,action)
		if clip in used or plan_clip(spec.kind,clip,128,12,8).is_empty() or (spec.kind == "creature" and clip not in Actor.Catalog.Animal.clips_for(design.archetype)):
			return "Unsupported or duplicate animation " + clip
		used.append(clip)
	return ""


func bake_recipe(spec: Dictionary, path: String, options := {}) -> Error:
	if not check_recipe(spec,options).is_empty():
		return ERR_INVALID_PARAMETER
	var design := Actor.resolve(spec)
	var actions := Actor.actions(spec.kind, design)
	var clips := []
	for action in options.get("actions",["idle","move","attack"]):
		clips.append(actions.get(action,action))
	return await capture(spec.kind, design, clips, options.get("pixels",128), options.get("fps",12),
		options.get("pitch",35), path, options.get("directions",16), options.get("passes",[]), spec)


func capture(kind: String, design: Dictionary, clips: Array, pixels: int, fps: int, pitch: int,
		path: String, directions := 8, passes := [], spec := {}) -> Error:
	if _view or clips.is_empty() or pixels < MIN_PIXELS or pixels > MAX_PIXELS or fps not in [12,16,24,30] or pitch < 0 or pitch > 90 or directions not in [8,16,32]:
		return ERR_INVALID_PARAMETER
	var layers := ["color"]
	for layer in passes:
		if layer not in PASSES or layer in layers or (layer in ["upper","lower"] and not can_split(kind,design)):
			return ERR_INVALID_PARAMETER
		layers.append(layer)
	var plan := {}
	var actions := {}
	_done = 0
	_total = 0
	for clip in clips:
		if not clip is String or plan.has(clip):
			return ERR_INVALID_PARAMETER
		var info := plan_clip(kind,clip,pixels,fps,directions)
		if info.is_empty() or (kind == "creature" and clip not in Actor.Catalog.Animal.clips_for(design.archetype)):
			return ERR_INVALID_PARAMETER
		plan[clip] = info
		_total += info.frames * directions * layers.size()
	var aliases := Actor.actions(kind,design)
	for key in aliases:
		if plan.has(aliases[key]):
			actions[key] = Atlas.stem(aliases[key])
	if DisplayServer.get_name() == "headless":
		return ERR_UNAVAILABLE
	if FileAccess.file_exists(path):
		return ERR_ALREADY_EXISTS
	_zip = ZIPPacker.new()
	var error := _zip.open(path)
	if error != OK:
		return error
	cancelled = false
	_meta = {"version":2,"kind":kind,"projection":"orthographic","frame_size":pixels,
		"directions":Atlas.names(directions),"view_degrees":pitch,"animations":plan,
		"actions":actions,"layers":layers,"recipe":spec,"sockets":{}}
	await _setup(kind, design, clips, pixels, pitch)
	if cancelled:
		error = ERR_SKIP
	else:
		error = await _render(layers,plan,pixels,directions,pitch)
	_tiles.clear()
	_materials.clear()
	_view.queue_free()
	_view = null
	if error == OK:
		progress.emit(_total,_total,"packaging")
		var first: String = actions.get("move",Atlas.stem(clips[0]))
		error = _write(kind + ".tscn",Atlas.scene_text(kind,first,_anchor).to_utf8_buffer())
	if error == OK:
		var radius: float = _meta.collision.radius * _meta.pixels_per_unit
		error = _write("body.tscn",Atlas.body_text(kind,radius).to_utf8_buffer())
	if error == OK and "normal" in layers:
		error = _write("lit_frames.tres",Atlas.frames_resource(plan,pixels,directions,"",true).to_utf8_buffer())
	if error == OK:
		error = _write("animations.json",JSON.stringify(_meta).to_utf8_buffer())
	var close_error := _zip.close()
	if error == OK:
		error = close_error
	if error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return error


func _write(filename: String, data: PackedByteArray) -> Error:
	if data.is_empty():
		return ERR_FILE_CORRUPT
	var error := _zip.start_file(filename)
	if error != OK:
		return error
	error = _zip.write_file(data)
	var end_error := _zip.close_file()
	return error if error != OK else end_error


func _setup(kind: String, design: Dictionary, clips: Array, pixels: int, pitch: int) -> void:
	_view = SubViewport.new()
	_view.size = GRID * (pixels * 2 if pixels <= 256 else pixels)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var probe := Rig.new()
	_view.add_child(probe)
	probe.build(kind,design)
	_tiles.append(probe)
	var bounds := AABB()
	for clip: String in clips:
		var info: Dictionary = _meta.animations[clip]
		for f in info.frames:
			probe.sample(clip,sample_time(info,f))
			bounds = bounds.merge(probe.bounds())
		await get_tree().process_frame
		if cancelled:
			return
	# Rotating around a single ground origin prevents drift across clips.
	var reach := Vector2(maxf(absf(bounds.position.x),absf(bounds.end.x)),maxf(absf(bounds.position.z),absf(bounds.end.z))).length()
	var angle := deg_to_rad(pitch)
	var vertical := bounds.size.y * cos(angle) + 2.0 * reach * sin(angle)
	_span = maxf(2.0 * reach,vertical) * 1.12
	var center := bounds.get_center().y * cos(angle)
	_anchor = Vector2i(roundi(pixels * 0.5),roundi(pixels * (0.5 + center / _span)))
	_meta.anchor = [_anchor.x,_anchor.y]
	_meta.pixels_per_unit = pixels / _span
	_meta.socket = probe.socket_name
	var defaults: Array = Actor.Catalog.CAPSULES[kind]
	_meta.collision = {"radius":_meta.recipe.get("radius",defaults[0]), "height":_meta.recipe.get("height",defaults[1])}
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = _span * GRID.y
	camera.position.z = _span * 5
	camera.far = _span * 12
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0,0,0,0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("edefff")
	env.ambient_light_energy = 0.54
	camera.environment = env
	_view.add_child(camera)
	camera.current = true
	_light(Vector3(-3,5,4),Color("fff2dd"),1.15)
	_light(Vector3(4,1,3),Color("d5e5ff"),0.52)
	_light(Vector3(1,3,-4),Color("fff0db"),1.4)
	for i in range(1,8):
		var tile := Rig.new()
		_view.add_child(tile)
		tile.build(kind,design)
		_tiles.append(tile)
	for i in 8:
		var x := (i % 4) - 2.0 + float(_anchor.x) / pixels
		var y := 1.0 - (i >> 2) - float(_anchor.y) / pixels
		_tiles[i].position = Vector3(x,y,0) * _span
		for item in _tiles[i].meshes:
			_materials[item] = item.material_override


func _light(direction: Vector3, tint: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.light_color = tint
	light.light_energy = energy
	_view.add_child(light)
	light.look_at(-direction,Vector3.UP)


func _render(layers: Array, plan: Dictionary, pixels: int, directions: int, pitch: int) -> Error:
	for layer: String in layers:
		var prefix := "" if layer == "color" else layer + "_"
		_prepare_layer(layer)
		for clip: String in plan:
			var info: Dictionary = plan[clip]
			if layer == "color":
				_meta.sockets[clip] = []
				for d in directions:
					_meta.sockets[clip].append([])
			var sheet := Image.create(info.columns * pixels, info.rows_per_direction * info.directions_per_sheet * pixels, false, Image.FORMAT_RGBA8)
			for page in info.files.size():
				sheet.fill(Color.TRANSPARENT)
				var start: int = (page % info.pages_per_bank) * info.frames_per_sheet
				var first := floori(float(page) / info.pages_per_bank) * int(info.directions_per_sheet)
				for base in range(first,first + info.directions_per_sheet,8):
					var tilt := Basis(Vector3.RIGHT,deg_to_rad(pitch))
					if layer == "shadow":
						tilt = Basis(Vector3.RIGHT,deg_to_rad(maxi(pitch,10))) * Basis.from_scale(Vector3(1,0.001,1))
					for i in 8:
						_tiles[i].basis = tilt * Basis(Vector3.UP, (base+i)*TAU/directions)
					for f in range(start,mini(info.frames,start+info.frames_per_sheet)):
						progress.emit(_done,_total,clip + " / " + layer)
						for tile in _tiles:
							tile.sample(clip,sample_time(info,f))
						_view.render_target_update_mode = SubViewport.UPDATE_ONCE
						await RenderingServer.frame_post_draw
						if cancelled:
							return ERR_SKIP
						var image := _view.get_texture().get_image()
						if image == null or image.is_empty():
							return ERR_CANT_ACQUIRE_RESOURCE
						image.convert(Image.FORMAT_RGBA8)
						image.fix_alpha_edges()
						if image.get_size() != GRID * pixels:
							image.resize(GRID.x*pixels,GRID.y*pixels,Image.INTERPOLATE_BILINEAR)
						for i in 8:
							var dest := frame_rect(info,pixels,base+i,f)
							var source := Vector2i(i%4,i>>2)*pixels
							sheet.blit_rect(image,Rect2i(source,dest.size),dest.position)
							if layer == "color":
								_meta.sockets[clip][base+i].append(_tiles[i].anchors(pixels/_span,_anchor))
						_done += 8
				var result := _write(prefix + info.files[page],sheet.save_png_to_buffer())
				if result != OK:
					return result
		var error := _write(prefix + "frames.tres",Atlas.frames_resource(plan,pixels,directions,prefix).to_utf8_buffer())
		if error != OK:
			return error
	return OK


func _prepare_layer(layer: String) -> void:
	var cache := {}
	for tile in _tiles:
		for item in tile.meshes:
			item.visible = true
			item.material_override = _materials[item]
			if layer == "color":
				continue
			if layer in ["upper","lower"]:
				item.visible = tile.upper(item) == (layer == "upper")
				continue
			if layer == "damaged":
				if tile.kind == "mech" and tile.model._base_name(item.name) in ["knee shield","knee cap side","knee bolt","shoulder armor","shoulder bolt"]:
					item.visible = false
					continue
				if tile.kind == "character" and String(item.name).begins_with("ThighPlate"):
					item.visible = false
					continue
			var source := item.get_active_material(0)
			if not cache.has(source):
				cache[source] = _pass_material(layer,source)
			item.material_override = cache[source]


func _pass_material(layer: String, source: Material) -> Material:
	# A separate, aligned visual state. Keep the same sockets, timing and collider.
	if layer == "damaged":
		if not source is BaseMaterial3D:
			return source
		var worn := source.duplicate() as BaseMaterial3D
		worn.albedo_color = source.albedo_color * Color(0.66,0.47,0.40)
		worn.roughness = 0.92
		if source.emission_enabled:
			worn.emission = Color("ff491f")
			worn.emission_energy_multiplier = 0.65
		return worn
	if layer in ["normal","depth"]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("map.gdshader")
		mat.set_shader_parameter("span",_span)
		mat.set_shader_parameter("depth_pass",layer == "depth")
		return mat
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.albedo_color = Color.BLACK
	if layer == "emission" and source is BaseMaterial3D and source.emission_enabled:
		flat.albedo_color = source.emission
	if layer == "mask":
		# RGB material classes: warm, cool and neutral. Excludes baked lighting.
		var color := Color.WHITE
		if source is BaseMaterial3D:
			color = source.albedo_color
		flat.albedo_color = Color.BLUE if color.s < 0.15 else (Color.RED if color.h < 0.2 or color.h >= 0.9 else Color.GREEN)
	return flat
