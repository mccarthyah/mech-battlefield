extends Node2D
## F6 to play. Tab switches renderer without resetting the encounter.
const Forge = preload("api.gd")
const Game = preload("combat.gd")
const Sprites = preload("sprite_set.gd")
const World = preload("arena_3d.gd")
const COUNTS := [50,100,250,500,1000]
const ANGLE := 41.0
const TILT := deg_to_rad(ANGLE)
const MINT := Color("58efcc")
const AMBER := Color("ffc06e")
var world := World.new()
var game := Game.new()
var player := Sprites.new()
var hunter := Sprites.new()
var recipes: Array
var live := false
var zoom := 1.0
var center: Vector2
var scale_px: float
var status := "Preparing arena"
var count := 12
var bench := -1
var frame := 0
var started := 0
var samples := []
var moving := false
var touched := {}
var stick := Vector2.ZERO
var aim_touch := Vector2.ZERO
var touch_fire := false


func _ready() -> void:
	recipes = JSON.parse_string(FileAccess.get_file_as_string("res://addons/character_forge/roster.json"))
	for idx in [0,3]:
		var spec: Dictionary = recipes[idx]
		var layers := ["upper","lower"] if idx == 0 else []
		var path := "user://forge_arena_v2_%s.zip" % spec.id
		if not FileAccess.file_exists(path):
			var baker := Forge.SpriteBaker.new()
			add_child(baker)
			baker.progress.connect(func(done,total,_clip):
				status = "Baking %s    %d%%" % [spec.id,roundi(100.0*done/total)])
			var opts := {"actions":["move"], "pixels":128, "pitch":int(ANGLE),
				"directions":32 if idx == 0 else 8, "passes":layers}
			var err := await baker.bake_recipe(spec,path,opts)
			baker.queue_free()
			if err != OK:
				status = error_string(err)
				return
		var set_data := player if idx == 0 else hunter
		var result := set_data.open(path,layers if idx == 0 else ["color"])
		if result != OK:
			status = "Cannot load " + path + "  /  " + error_string(result)
			return
	add_child(world)
	world.build(recipes[0],recipes[3],TILT)
	_reset()
	status = ""
	if "--benchmark" in OS.get_cmdline_user_args():
		_start_benchmark()


func _reset() -> void:
	game = Game.new()
	game.setup(recipes[0],recipes[3],count)


func _unhandled_input(event: InputEvent) -> void:
	if not status.is_empty() or bench >= 0:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.y < 52:
				if event.position.x < center.x:
					live = not live
				else:
					_start_benchmark()
				return
			if game.health <= 0:
				_reset()
			touched[event.index] = event.position
			if event.position.x >= center.x:
				touch_fire = true
				aim_touch = event.position - center
		elif touched.has(event.index):
			if touched[event.index].x < center.x:
				stick = Vector2.ZERO
			else:
				touch_fire = false
			touched.erase(event.index)
	if event is InputEventScreenDrag and touched.has(event.index):
		if touched[event.index].x < center.x:
			stick = ((event.position - touched[event.index])/64.0).limit_length()
		else:
			aim_touch = event.position - center
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom * (1.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.91),0.55,2.5)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB: live = not live
			KEY_R: _reset()
			KEY_B: _start_benchmark()
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:
				count = COUNTS[event.keycode - KEY_1]
				_reset()


func _process(delta: float) -> void:
	queue_redraw()
	center = get_viewport_rect().size * 0.5
	scale_px = center.y * 2.0 * zoom / 16.0
	if not status.is_empty():
		return
	var move := Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	var aim := get_viewport().get_mouse_position()-center
	aim.y /= sin(TILT)
	var shoot := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if DisplayServer.is_touchscreen_available() and not touched.is_empty():
		move = stick
		aim = aim_touch / Vector2(1,sin(TILT))
		shoot = touch_fire
	if bench >= 0:
		if _measure():
			return
		delta = 1.0/60.0
		move = Vector2.RIGHT
		aim = Vector2.from_angle(frame*0.09)
		shoot = true
	moving = move != Vector2.ZERO
	game.step(minf(delta,0.1),move,aim,shoot)
	world.visible = live
	if live:
		world.update_view(game,center.y * 2.0 / scale_px,moving)


func _ground(offset: Vector2) -> Vector2:
	return center + offset * Vector2(1,sin(TILT)) * scale_px


func _sprite(data: Sprites, cell: Dictionary, at: Vector2) -> void:
	var factor := scale_px / float(data.manifest.pixels_per_unit)
	var rect := Rect2(at - cell.origin * factor,Vector2(cell.region.size) * factor)
	draw_texture_rect_region(cell.texture,rect,cell.region)


func _text(at: Vector2, message: String, color := Color.WHITE, size := 16) -> void:
	draw_string(ThemeDB.fallback_font,at,message,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)


func _draw() -> void:
	var screen := get_viewport_rect()
	if not live:
		draw_rect(screen,Color("101d29"))
	if not status.is_empty():
		_text(center-Vector2(107,0),status,MINT,18)
		return
	var spacing := Vector2(2,2*sin(TILT))*scale_px
	var start := _ground(-game.pilot).posmodv(spacing)
	for x in range(ceili(screen.size.x/spacing.x)):
		var u := start.x + spacing.x*x
		draw_line(Vector2(u,0),Vector2(u,screen.size.y),Color("68c4d21a"))
	for y in range(ceili(screen.size.y/spacing.y)):
		var v := start.y + spacing.y*y
		draw_line(Vector2(0,v),Vector2(screen.size.x,v),Color("68c4d21a"))
	draw_arc(center,scale_px*1.05,0,TAU,64,Color("58efcc80"),2,true)
	var muzzle := world.hand_position()
	if not live:
		var lower := player.sample("move",game.facing,game.stride,"lower",16)
		var upper := player.sample("move",game.aim,game.stride,"upper",32)
		var shift: Vector2 = (lower.waist - upper.waist)*scale_px/player.manifest.pixels_per_unit
		muzzle = center + shift + upper.socket*scale_px/player.manifest.pixels_per_unit
		# All hunters share one animation clock. Resolve just eight atlas cells.
		var cells := []
		for i in 8:
			cells.append(hunter.sample("move",Vector2.DOWN.rotated(-i*TAU/8),game.time,"color",8))
		var order := game.units.duplicate()
		order.append(game.pilot)
		order.sort_custom(func(a,b): return a.y < b.y)
		for pos in order:
			if pos == game.pilot:
				_sprite(player,lower,center)
				_sprite(player,upper,center+shift)
			else:
				var delta: Vector2 = pos-game.pilot
				var at := _ground(delta)
				var d := posmod(roundi(atan2(-delta.x,-delta.y)*8/TAU),8)
				_sprite(hunter,cells[d],at)
	var barrel := _ground(game.aim*0.94) - center
	draw_line(muzzle,muzzle+barrel,Color("070d19"),scale_px*0.17,true)
	draw_line(muzzle,muzzle+barrel,Color("adc9d4"),scale_px*0.08,true)
	muzzle += barrel
	draw_circle(muzzle,scale_px*0.06,AMBER)
	if game.fire_delay > 0.045:
		var target := _ground(game.hit-game.pilot)
		draw_line(muzzle,target,AMBER,2,true)
		draw_circle(target,4,Color.WHITE)
	var edge := screen.size.y
	draw_rect(Rect2(0,0,screen.size.x,50),Color("09131ff5"))
	draw_rect(Rect2(0,edge-38,screen.size.x,38),Color("09131ff5"))
	_text(Vector2(20,31),"FORGE   /   RANGE",MINT,17)
	_text(Vector2(198,31),"3D   •   LOD" if live else "2D   •   ATLAS",AMBER)
	_text(Vector2(345,31),"%d HOSTILES      %d HP      %d KILLS" % [count,game.health,game.score])
	if screen.size.x >= 800 and game.time > 1.0:
		_text(Vector2(screen.size.x-106,31),"%d FPS" % Engine.get_frames_per_second(),MINT)
	if bench >= 0:
		_text(Vector2(20,edge-13),"BENCHMARK    %d / 10      %d enemies" % [bench+1,count],AMBER)
	elif DisplayServer.is_touchscreen_available():
		_text(Vector2(20,edge-13),"Drag left to move, right to fire. Tap header left for renderer, right for benchmark.",MINT,14)
	else:
		_text(Vector2(20,edge-13),"WASD   Move       Mouse   Aim / Fire       Wheel   Zoom       Tab   Renderer       1–5   Crowd       R   Reset       B   Benchmark",Color("b6ccd6"),14)
	if game.health <= 0:
		_text(center+Vector2(-104,65),"DOWN    /    R to restart",AMBER,19)


func _start_benchmark() -> void:
	touched.clear()
	stick = Vector2.ZERO
	touch_fire = false
	bench = 0
	frame = 0
	zoom = 1
	samples.clear()


func _measure() -> bool:
	if frame == 132:
		var elapsed := Time.get_ticks_usec()-started
		var row := {"backend":"3d" if live else "2d","enemies":count,
			"frames":120,"ms":elapsed/120000.0,"fps":120000000.0/maxi(1,elapsed)}
		samples.append(row)
		print(JSON.stringify(row))
		bench += 1
		frame = 0
		if bench == 10:
			var report := {"results":samples,"gpu":RenderingServer.get_video_adapter_name(),
				"platform":OS.get_name(),"resolution":[center.x*2,center.y*2],
				"renderer":RenderingServer.get_current_rendering_method()}
			var path := "user://forge_benchmark_%d.json" % Time.get_unix_time_from_system()
			var out := FileAccess.open(path,FileAccess.WRITE)
			var failed := out == null
			if out:
				out.store_string(JSON.stringify(report,"\t"))
				out.close()
				print(ProjectSettings.globalize_path(path))
			bench = -1
			count = 12
			_reset()
			if "--benchmark" in OS.get_cmdline_user_args():
				get_tree().quit(int(failed))
			return true
	if frame == 0:
		live = bench % 2 == 1
		count = COUNTS[bench/2]
		_reset()
	if frame == 12:
		started = Time.get_ticks_usec()
	frame += 1
	return false
