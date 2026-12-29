extends SceneTree

func _initialize():
	run.call_deferred()

func check(ok, description):
	if not ok:
		push_error(description)
		quit(1)
		return false
	return true

func press(code):
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	

func button(index, down := true):
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func stick(axis, value):
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run():
	change_scene_to_file("res://battle.tscn")
	await scene_changed
	var game = current_scene
	press(KEY_ENTER)
	await physics_frame
	await physics_frame
	press(KEY_ESCAPE)
	await process_frame
	if not check(paused,"Pause"): return
	press(KEY_ESCAPE)
	await process_frame
	if not check(not paused,"Resume"): return
	game.set_physics_process(false)
	var enemy = game.enemies[0]
	var home: Vector3 = enemy.position
	var full_arm: float = game.arm_length
	enemy.position = Vector3(0.42,0,1.8)
	await physics_frame
	game.update_camera(1.0/60)
	if not check(absf(game.arm_length-full_arm)<0.001,"Enemies cannot push camera"): return
	enemy.position = home
	game.basin.solid(Vector3(0,1.5,2),Vector3(4,3,0.4))
	var wall = game.basin.get_child(-1)
	await physics_frame
	game.update_camera(1.0/60)
	if not check(game.arm_length<2 and game.arm_length>1,"Camera stops before cover"): return
	wall.free()
	await physics_frame
	game.update_camera(1.0/60)
	if not check(game.arm_length>2 and game.arm_length<full_arm-1,"Smooth camera recovery"): return
	game.update_camera(1)
	for w in 4:
		var initial = enemy.health
		game.weapon = w
		game.target = enemy.position+Vector3.UP
		game.fire()
		for i in 180:
			for s in game.shots.duplicate():
				game.fly(s,1.0/60)
		if not check(enemy.health<initial,"Weapon %d missed"%w): return
		print(game.WEAPONS[w]," damage ",initial-enemy.health)
		enemy.health = 250
	enemy.set_meta("fire",0)
	enemy.position = Vector3(0,0,-12)
	await physics_frame
	game.advance(enemy,0.016)
	for i in 80:
		for shot in game.shots.duplicate():
			game.fly(shot,1.0/60)
	if not check(game.pilot.health==232,"Enemy projectile"): return
	var look := InputEventMouseMotion.new()
	look.relative = Vector2(120,15)
	look.screen_relative = look.relative
	game.handle_input(look)
	game.update_camera(1)
	if not check(game.camera.rotation.y < -0.25,"Camera yaw"): return
	var alien = game.enemies[1]
	alien.position = Vector3(0,0,-1.4)
	alien.set_meta("fire",0)
	await physics_frame
	game.advance(alien,0.016)
	if not check(game.pilot.health<232,"Melee"): return
	for wave in 3:
		for e in game.enemies.duplicate():
			game.damage(e,500)
		game._physics_process(3.1)
		await physics_frame
	if not check(game.state=="won" and game.kills==21,"Wave completion"): return
	press(KEY_R)
	await scene_changed
	if not check(current_scene.state=="ready","Restart"): return
	current_scene.set_state("live")
	current_scene.hurt(500)
	await physics_frame
	await physics_frame
	if not check(current_scene.state=="lost","Defeat"): return
	button(JOY_BUTTON_A)
	await scene_changed
	game = current_scene
	if not check(game.state=="ready","Pad restart"): return
	button(JOY_BUTTON_A,false)
	button(JOY_BUTTON_A)
	if not check(game.state=="live" and game.using_pad,"Pad deploy"): return
	button(JOY_BUTTON_LEFT_SHOULDER)
	if not check(game.weapon==3,"Previous weapon"): return
	button(JOY_BUTTON_RIGHT_SHOULDER)
	button(JOY_BUTTON_DPAD_UP)
	if not check(game.weapon==0 and game.zoom<4.6,"Next weapon and zoom"): return
	stick(JOY_AXIS_LEFT_X,0.1)
	stick(JOY_AXIS_RIGHT_X,0.1)
	await physics_frame
	await physics_frame
	if not check(game.pilot.velocity.is_zero_approx() and game.yaw==0,"Stick drift"): return
	stick(JOY_AXIS_LEFT_Y,-0.6)
	await physics_frame
	if not check(game.pilot.velocity.z<0 and game.pilot.velocity.length()<6,"Analog move"): return
	stick(JOY_AXIS_LEFT_Y,-1)
	stick(JOY_AXIS_RIGHT_X,0.8)
	stick(JOY_AXIS_RIGHT_Y,-0.5)
	stick(JOY_AXIS_TRIGGER_LEFT,1)
	stick(JOY_AXIS_TRIGGER_RIGHT,1)
	button(JOY_BUTTON_LEFT_STICK)
	await physics_frame
	if not check(game.pilot.velocity.length()>9 and game.yaw<0 and game.pitch> -0.081,"Sprint and look"): return
	if not check(game.ads and game.firing and game.cooldown>0,"Triggers"): return
	for axis in 6:
		stick(axis,0)
	button(JOY_BUTTON_LEFT_STICK,false)
	await physics_frame
	if not check(not game.ads and not game.firing and not game.moving,"Release"): return
	button(JOY_BUTTON_START)
	if not check(paused,"Pad pause"): return
	button(JOY_BUTTON_START,false)
	button(JOY_BUTTON_START)
	if not check(not paused,"Pad resume"): return
	game._pad_connection(0,false)
	if not check(paused and not game.using_pad,"Disconnect pause"): return
	press(KEY_ESCAPE)
	if not check(not paused,"Keyboard takeover"): return
	game.set_state("ready")
	await create_timer(0.4).timeout
	print("PASS")
	quit()
