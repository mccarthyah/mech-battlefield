extends SceneTree
## Headless touch test: drives touch_controls.gd with synthetic
## InputEventScreenTouch / InputEventScreenDrag events, the same way
## tests.gd drives keyboard and gamepad events. Run with:
## godot --headless --script test_touch_controls.gd

func _initialize():
	run.call_deferred()

func check(ok, description):
	if not ok:
		push_error(description)
		quit(1)
		return false
	return true

func touch(ctrl, index: int, pos: Vector2, pressed: bool):
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = pos
	event.pressed = pressed
	ctrl._input(event)

func drag(ctrl, index: int, pos: Vector2, relative: Vector2):
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = pos
	event.relative = relative
	ctrl._input(event)

# End-to-end delivery through the viewport input pipeline, the way a real
# browser touch arrives. This guards the regression where look drags that
# were handled in _gui_input never reached the control on mobile web.
# parse_input_event expects window coordinates, so convert from the
# control's viewport coordinates (the headless window is 64x64 while the
# stretched viewport is much larger).
func to_window(ctrl, viewport_pos: Vector2) -> Vector2:
	var viewport_size: Vector2 = ctrl.get_viewport_rect().size
	return viewport_pos*(Vector2(root.size)/viewport_size)

func parse_touch(ctrl, index: int, pos: Vector2, pressed: bool):
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = to_window(ctrl,pos)
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func parse_drag(ctrl, index: int, pos: Vector2, relative: Vector2):
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = to_window(ctrl,pos)
	event.relative = to_window(ctrl,relative)
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run():
	change_scene_to_file("res://battle.tscn")
	await scene_changed
	await process_frame
	await process_frame
	await process_frame
	var game = current_scene
	var ctrl = game.touch_controls
	if not check(ctrl != null, "Touch controls created"): return
	game.set_physics_process(false)
	# Deploy through the on-screen button via the real input pipeline.
	parse_touch(ctrl,0,ctrl.primary_rect().get_center(),true)
	await process_frame
	await process_frame
	parse_touch(ctrl,0,ctrl.primary_rect().get_center(),false)
	Input.flush_buffered_events()
	if not check(game.state=="live" and game.is_touch_mode(),"Touch deploy via input pipeline"): return
	# Left stick: push up to move forward, release to stop.
	touch(ctrl,1,ctrl.move_base()+Vector2(0,-50),true)
	if not check(game.touch_move.y < -0.7,"Stick up"): return
	game._physics_process(1.0/60)
	if not check(game.pilot.velocity.z < 0,"Stick moves forward"): return
	# Pushing the stick to the rim sprints.
	drag(ctrl,1,ctrl.move_base()+Vector2(0,-300),Vector2.ZERO)
	if not check(is_equal_approx(game.touch_move.length(),1.0),"Stick rim clamped"): return
	game._physics_process(1.0/60)
	if not check(game.pilot.velocity.length()>9,"Stick rim sprints"): return
	touch(ctrl,1,ctrl.move_base(),false)
	if not check(game.touch_move == Vector2.ZERO,"Stick release clears move"): return
	# FIRE button: tap toggles auto-fire; dragging with that finger aims.
	game.yaw = 0
	touch(ctrl,2,ctrl.fire_center(),true)
	if not check(game.touch_fire and ctrl.auto_fire,"Fire tap starts auto-fire"): return
	drag(ctrl,2,ctrl.fire_center()+Vector2(120,0),Vector2(120,0))
	if not check(game.yaw < -0.2,"Fire drag aims"): return
	game.enemies[0].position = Vector3(0,0,-12)
	game.target = game.enemies[0].position+Vector3.UP
	game._physics_process(1.0/60)
	if not check(game.firing and game.cooldown>0,"Auto-fire shoots"): return
	# Lifting the tapping finger keeps auto-fire running...
	touch(ctrl,2,ctrl.fire_center(),false)
	if not check(game.touch_fire and ctrl.auto_fire,"Auto-fire persists after release"): return
	# ...until FIRE is tapped again.
	touch(ctrl,2,ctrl.fire_center(),true)
	if not check(not game.touch_fire and not ctrl.auto_fire,"Second fire tap stops auto-fire"): return
	touch(ctrl,2,ctrl.fire_center(),false)
	# AIM hold button lowers sensitivity and zooms.
	touch(ctrl,3,ctrl.aim_center(),true)
	game._physics_process(1.0/60)
	if not check(game.ads,"Aim button aims down sights"): return
	touch(ctrl,3,ctrl.aim_center(),false)
	# Weapon buttons select directly.
	touch(ctrl,4,ctrl.weapon_button_rect(2).get_center(),true)
	touch(ctrl,4,ctrl.weapon_button_rect(2).get_center(),false)
	if not check(game.weapon==2,"Weapon button 3"): return
	touch(ctrl,4,ctrl.weapon_button_rect(0).get_center(),true)
	touch(ctrl,4,ctrl.weapon_button_rect(0).get_center(),false)
	if not check(game.weapon==0,"Weapon button 1"): return
	# Zoom buttons.
	touch(ctrl,4,ctrl.zoom_in_center(),true)
	touch(ctrl,4,ctrl.zoom_in_center(),false)
	if not check(game.zoom < 4.6,"Zoom in button"): return
	touch(ctrl,4,ctrl.zoom_out_center(),true)
	touch(ctrl,4,ctrl.zoom_out_center(),false)
	if not check(game.zoom >= 4.6,"Zoom out button"): return
	# Sprint toggle button.
	touch(ctrl,4,ctrl.sprint_center(),true)
	touch(ctrl,4,ctrl.sprint_center(),false)
	if not check(game.touch_sprint_toggle,"Sprint toggle on"): return
	touch(ctrl,4,ctrl.sprint_center(),true)
	touch(ctrl,4,ctrl.sprint_center(),false)
	if not check(not game.touch_sprint_toggle,"Sprint toggle off"): return
	# Dragging the right side looks around (via the real input pipeline).
	var s = ctrl.stage()
	var look_pos := Vector2(s.x*0.62,s.y*0.5)
	var yaw_before: float = game.yaw
	var pitch_before: float = game.pitch
	parse_touch(ctrl,5,look_pos,true)
	parse_drag(ctrl,5,look_pos+Vector2(100,-50),Vector2(100,-50))
	await process_frame
	await process_frame
	if not check(game.yaw < yaw_before and game.pitch > pitch_before,"Right side drag looks via input pipeline"): return
	parse_touch(ctrl,5,look_pos,false)
	Input.flush_buffered_events()
	# Touch owns the camera. Browser mouse echoes, a connected stick and
	# tiny button movements must not steer a stationary view.
	touch(ctrl,2,ctrl.fire_center(),true)
	touch(ctrl,3,ctrl.aim_center(),true)
	yaw_before = game.yaw
	pitch_before = game.pitch
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(160,80)
	mouse.screen_relative = mouse.relative
	game.handle_input(mouse)
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_RIGHT_X
	stick.axis_value = 0.8
	game.handle_input(stick)
	Input.action_press("look_right",0.8)
	for i in 6:
		drag(ctrl,2,ctrl.fire_center()+Vector2(i,1),Vector2(500,100))
		drag(ctrl,3,ctrl.aim_center()+Vector2(22*i,0),Vector2(22,0))
		game._physics_process(1.0/60)
	Input.action_release("look_right")
	if not check(game.yaw==yaw_before and game.pitch==pitch_before,"No phantom touch look"): return
	touch(ctrl,5,look_pos,true)
	drag(ctrl,2,ctrl.fire_center()+Vector2(75,0),Vector2(70,0))
	if not check(game.yaw==yaw_before,"Only one thumb steers"): return
	drag(ctrl,5,look_pos+Vector2(50,0),Vector2(-800,300))
	if not check(game.yaw<yaw_before and game.yaw>yaw_before-0.07 and game.pitch==pitch_before,"Per-finger position beats corrupt delta"): return
	yaw_before = game.yaw
	drag(ctrl,5,Vector2.ZERO,Vector2(100,200))
	touch(ctrl,5,Vector2.ZERO,false)
	drag(ctrl,5,look_pos,Vector2(900,300))
	touch(ctrl,2,ctrl.fire_center(),false)
	touch(ctrl,3,ctrl.aim_center(),false)
	game._physics_process(1.0/60)
	if not check(game.yaw==yaw_before and game.pitch==pitch_before,"Release and contact jumps"): return
	# A raw touch routed through handle_input only marks touch mode; it
	# must not deploy, fire or otherwise double-act the buttons.
	var raw := InputEventScreenTouch.new()
	raw.index = 9
	raw.position = Vector2(10,10)
	raw.pressed = true
	game.handle_input(raw)
	if not check(game.state=="live" and game.is_touch_mode(),"Raw touch marks touch mode only"): return
	# Pause button pauses (and stops auto-fire), RESUME button resumes.
	# Earlier segments may have left auto-fire on; normalize to off first.
	if ctrl.auto_fire:
		touch(ctrl,2,ctrl.fire_center(),true)
		touch(ctrl,2,ctrl.fire_center(),false)
	touch(ctrl,2,ctrl.fire_center(),true)
	touch(ctrl,2,ctrl.fire_center(),false)
	if not check(game.touch_fire,"Auto-fire on before pause"): return
	touch(ctrl,6,ctrl.pause_rect().get_center(),true)
	touch(ctrl,6,ctrl.pause_rect().get_center(),false)
	if not check(paused and game.state=="paused","Pause button pauses"): return
	if not check(not game.touch_fire and not ctrl.auto_fire,"Pause stops auto-fire"): return
	touch(ctrl,7,ctrl.primary_rect().get_center(),true)
	touch(ctrl,7,ctrl.primary_rect().get_center(),false)
	if not check(not paused and game.state=="live","Resume button resumes"): return
	# RESTART button from the pause menu reloads into the ready state.
	game.toggle_pause()
	touch(ctrl,8,ctrl.restart_rect().get_center(),true)
	await scene_changed
	await process_frame
	if not check(current_scene.state=="ready","Restart button restarts"): return
	print("PASS touch controls")
	quit(0)
