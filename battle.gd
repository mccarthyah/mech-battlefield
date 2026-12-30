extends Node3D

const Forge = preload("res://addons/character_forge/api.gd")
const Basin = preload("res://basin.gd")
const Hud = preload("res://hud.gd")
const TouchControls = preload("res://touch_controls.gd")
const WEAPONS = ["LASER", "MACHINE GUN", "ROCKET LAUNCHER", "GRENADE LAUNCHER"]
const COLORS = [Color("60ffff"), Color("ffdc72"), Color("ff7136"), Color("baff59")]
const DELAY = [0.075, 0.09, 1.15, 0.85]
const HULL = 250
const Gait = preload("res://gait.gd")
var pilot: Forge.Actor
var enemies: Array[Forge.Actor] = []
var shots: Array[Dictionary] = []
var audio := preload("res://effects.gd").new()
var basin := Basin.new()
var camera := Camera3D.new()
var hud := Hud.new()
var yaw := 0.0
var pitch := -0.081
var zoom := 4.6
var chase_distance := 4.6
var arm_length := 0.0
var camera_probe := PhysicsShapeQueryParameters3D.new()
var wave := 0
var kills := 0
var delay := 0.0
var weapon := 0
var cooldown := 0.0
var flash := 0.0
var hit := 0.0
var state := "ready"
var target := Vector3.ZERO
var moving := false
var ads := false
var firing := false
var using_pad := false
var pad_id := -1
var touch_controls
var touch_move := Vector2.ZERO
var touch_fire := false
var touch_aim := false
var touch_sprint_toggle := false
var using_touch := false

func _ready():
	var sphere := SphereShape3D.new()
	sphere.radius = 0.2
	camera_probe.shape = sphere
	camera_probe.collision_mask = Basin.CAMERA_MASK
	using_touch = DisplayServer.is_touchscreen_available()
	Input.joy_connection_changed.connect(_pad_connection)
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		_pad_connection(pads[0],true)
	add_child(audio)
	add_child(basin)
	pilot = Forge.spawn(self,{"id":"Vanguard","kind":"mech","role":"player","preset":"Guardian",
		"health":HULL,"speed":6,"radius":0.62,"height":2.1,
		"overrides":{"blue":"167992","yellow":"ffac24","glow":"68faff","gun":2,"sensor":2}})
	add_child(camera)
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_controls = TouchControls.new()
	touch_controls.game = self
	hud.add_child(touch_controls)
	touch_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camera.current = true
	next_wave()
	update_camera(1)
	pilot.rotation.y = -0.57
	camera.position = Vector3(-0.94,1.14,2.93)
	camera.rotation = Vector3(-0.04,0,0)
	camera.fov = 51

func next_wave():
	wave += 1
	pilot.health = minf(HULL,pilot.health+60)
	for i in 3+wave*2:
		var mech := i%3 == 0
		var spec := {"id":"Hostile%d"%i,"role":"enemy","kind":"mech" if mech else "alien",
			"preset":"Hazard Red" if mech else "Rift sentinel",
			"speed":2.25 if mech else 3.5+wave*0.35,"health":145 if mech else 62,
			"radius":0.63 if mech else 0.54,"height":2.15 if mech else 1.95}
		if mech:
			spec.overrides = {"blue":"ad2723","glow":"ff532d","cab":2,"chassis":wave%3}
		else:
			spec.overrides = {"colors":["252039","653688","ccf4bf","aaff48"],"crest":2,"scale":1.1}
		var angle: float = [-0.044,-0.35,0.48,-0.72,0.83][i] if wave == 1 else i*TAU/(3+wave*2)
		var p := pilot.position+Vector3.FORWARD.rotated(Vector3.UP,angle)*(24 if mech else 16+i)
		if p.length()>55:
			p = pilot.position.move_toward(Vector3.ZERO,32)+Vector3.RIGHT*(i-4)*2
		for body in basin.get_children():
			if body is StaticBody3D and body.position.y>0 and p.distance_to(body.position)<4:
				p.z += 4 if p.z>body.position.z else -4
		var enemy := Forge.spawn(self,spec,p)
		enemy.set_meta("fire",1.4+i*0.25)
		enemy.rotation.y = atan2(pilot.position.x-p.x,pilot.position.z-p.z)
		enemies.append(enemy)

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == "live":
		set_state("paused")

func set_state(value):
	if state=="ready" and value=="live":
		pilot.rotation.y = PI
		update_camera(1)
	state = value
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if value=="live" and not using_touch else Input.MOUSE_MODE_VISIBLE
	get_tree().paused = value=="paused"
	if value!="live" and touch_controls != null:
		touch_controls.release_all()
	hud.queue_redraw()

func is_touch_mode() -> bool:
	return using_touch

func use_touch():
	if not using_touch and state=="live":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	using_touch = true
	using_pad = false
	hud.queue_redraw()

func leave_touch():
	if using_touch:
		touch_controls.release_all()
		using_touch = false
		touch_controls.queue_redraw()
		if state=="live":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func set_touch_move(value: Vector2):
	touch_move = value.limit_length()

func set_touch_fire(value: bool):
	touch_fire = value

func set_touch_aim(value: bool):
	touch_aim = value

func select_weapon(index: int):
	weapon = clampi(index,0,WEAPONS.size()-1)

func cycle_weapon(step: int):
	weapon = wrapi(weapon+step,0,WEAPONS.size())

# Positive steps zoom out (wheel down / D-pad down), negative zoom in.
func adjust_zoom(step: int):
	zoom = clampf(zoom+0.45*step,2.4,9.0)

func primary_action():
	if state in ["ready","paused"]:
		set_state("live")
	elif state in ["lost","won"]:
		restart()

func toggle_pause():
	if state=="live":
		set_state("paused")
	elif state=="paused":
		set_state("live")

func _pad_connection(device: int, connected: bool):
	if connected and pad_id == -1:
		pad_id = device
		using_pad = not using_touch
	elif not connected and device == pad_id:
		if using_pad and state == "live":
			set_state("paused")
		pad_id = -1
		using_pad = false
	hud.queue_redraw()

func restart():
	set_state("ready")
	get_tree().reload_current_scene.call_deferred()

func handle_input(event):
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		# TouchControls (a child of the HUD) acts on these via _input and
		# marks claimed touches handled. use_touch() records touch as the
		# owning input so the HUD switches prompts and mouse capture stays
		# off. Acting here too would double-trigger the on-screen buttons.
		use_touch()
		return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if using_touch and event is InputEventMouse and touch_controls.has_contacts():
		return
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value)>0.2):
		if using_touch and event is InputEventJoypadMotion:
			return
		leave_touch()
		using_pad = true
		pad_id = event.device
		hud.queue_redraw()
	elif (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		leave_touch()
		using_pad = false
		hud.queue_redraw()
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_START:
				if state in ["ready","paused","live"]:
					set_state("paused" if state=="live" else "live")
			JOY_BUTTON_A:
				if state in ["ready","paused"]:
					set_state("live")
				elif state in ["lost","won"]:
					restart()
			JOY_BUTTON_Y:
				if state=="paused":
					restart()
			JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER:
				if state=="live":
					var step := 1 if event.button_index==JOY_BUTTON_RIGHT_SHOULDER else -1
					weapon = wrapi(weapon+step,0,WEAPONS.size())
			JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN:
				if state=="live":
					adjust_zoom(-1 if event.button_index==JOY_BUTTON_DPAD_UP else 1)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if state in ["paused","live"]:
					set_state("paused" if state=="live" else "live")
			KEY_R:
				if state in ["lost","won","paused"]:
					restart()
			KEY_ENTER:
				if state in ["ready","paused"]:
					set_state("live")
			KEY_1,KEY_2,KEY_3,KEY_4:
				weapon = event.keycode-KEY_1
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT and state in ["ready","paused"]:
			set_state("live")
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:
			adjust_zoom(-1)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			adjust_zoom(1)
	if event is InputEventMouseMotion and state=="live" and not using_touch:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
			return
		# Screen pixels are independent of the canvas stretch and browser size.
		var delta: Vector2 = event.screen_relative
		if delta.is_zero_approx() or delta.length()>450:
			return
		using_pad = false
		look_delta(delta,ads)

func look_delta(delta: Vector2, precision: bool):
	var sensitivity := 0.00105 if precision else 0.0022
	yaw -= delta.x*sensitivity
	pitch = clampf(pitch-delta.y*sensitivity,-1.05,0.69)

func trace(a: Vector3,b: Vector3,exclude: Array[RID]) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,exclude))

func update_camera(dt):
	var blend := 1.0-exp(-12.0*dt)
	camera.fov = lerpf(camera.fov,38 if ads else 63,blend)
	chase_distance = lerpf(chase_distance,zoom*(0.65 if ads else 1.0),blend)
	camera.rotation = Vector3(pitch,yaw,0)
	var pivot := pilot.position+Vector3.UP*1.65
	var offset := camera.basis*Vector3(1.05,0.64,chase_distance)
	# Only the landscape can shorten the arm. Actors crossing it must not
	# pull the camera into the cockpit. Retract immediately, ease back out.
	camera_probe.transform = Transform3D(Basis.IDENTITY,pivot)
	camera_probe.motion = offset
	var safe := get_world_3d().direct_space_state.cast_motion(camera_probe)[0] * offset.length()
	arm_length = minf(safe,lerpf(arm_length,safe,blend))
	camera.position = pivot + offset.normalized()*arm_length

func _physics_process(dt):
	hud.queue_redraw()
	if state!="live":
		return
	flash = maxf(0,flash-dt)
	hit = maxf(0,hit-dt)
	cooldown = maxf(0,cooldown-dt)
	ads = touch_aim if using_touch else (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_action_pressed("aim"))
	var look := Input.get_vector("look_left","look_right","look_up","look_down") if using_pad and not using_touch else Vector2.ZERO
	# Keep small stick corrections precise and full turns fast.
	look *= (0.35+0.65*look.length())*dt*(0.45 if ads else 1.0)
	yaw -= look.x*3.3
	pitch = clampf(pitch-look.y*2.3,-1.05,0.69)
	var move := Vector2.ZERO if using_touch else Input.get_vector("move_left","move_right","move_forward","move_back")
	move.x += float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A))
	move.y += float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))
	move += touch_move
	var axis := Vector3(move.x,0,move.y).limit_length()
	var sprint := Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("sprint") or touch_sprint_toggle or touch_move.length()>0.92
	pilot.rotation.y = yaw+PI
	pilot.velocity = axis.rotated(Vector3.UP,yaw)*pilot.speed*(1.65 if sprint else 1.)
	var before := pilot.position
	pilot.move_and_slide()
	pilot.position = pilot.position.limit_length(59)
	var trigger := touch_fire if using_touch else (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed("fire"))
	var was_moving := moving
	moving = Gait.update(pilot,pilot.position-before,dt)
	if not moving and (was_moving or firing != trigger):
		pilot.play("attack" if trigger else "idle")
	firing = trigger
	update_camera(dt)
	var end := camera.position-camera.basis.z*145
	target = trace(camera.position,end,[pilot.get_rid()]).get("position",end)
	if trigger and cooldown<=0:
		fire()
	for enemy in enemies:
		advance(enemy,dt)
	for shot in shots.duplicate():
		fly(shot,dt)
	if pilot.health<=0:
		set_state("lost")
	elif enemies.is_empty():
		if wave==3:
			set_state("won")
		else:
			delay += dt
			if delay>=3:
				delay = 0
				next_wave()

func advance(enemy: Forge.Actor,dt):
	var mech: bool = enemy.recipe.kind=="mech"
	var delta := pilot.position-enemy.position
	var dir := delta.normalized()
	enemy.rotation.y = atan2(dir.x,dir.z)
	var muzzle := enemy.position+Vector3.UP*1.24
	var aim := pilot.position+Vector3.UP
	var sight := trace(muzzle,aim,[enemy.get_rid()])
	var walk: bool = delta.length()>(18 if mech else 1.65) or sight.get("collider")!=pilot
	var timer: float = float(enemy.get_meta("fire"))-dt
	var before := enemy.position
	if walk:
		enemy.velocity = dir*enemy.speed
		if enemy.test_move(enemy.transform,dir*0.45):
			enemy.velocity = dir.cross(Vector3.UP)*enemy.speed
		enemy.move_and_slide()
	else:
		enemy.velocity = Vector3.ZERO
	var travel := enemy.position-before
	if travel.length_squared()>0.00000001:
		enemy.rotation.y = atan2(travel.x,travel.z)
	Gait.update(enemy,travel,dt)
	if not walk and timer<=0:
		timer = 2.6 if mech else 1.18
		enemy.play("attack")
		if mech:
			launch(muzzle,muzzle.direction_to(aim)*15,-1,enemy)
		else:
			hurt(11)
	enemy.set_meta("fire",timer)

func hurt(amount):
	pilot.take_damage(amount)
	flash = 0.27

func fire():
	audio.play(weapon)
	cooldown = DELAY[weapon]
	var shoulder := pilot.position+Vector3.UP*1.53
	var muzzle := shoulder+camera.basis.x*0.89
	if trace(shoulder,muzzle,[pilot.get_rid()]):
		muzzle = shoulder
	var dir := muzzle.direction_to(target)
	if weapon==1:
		dir = (dir+Vector3(randf_range(-0.014,0.014),randf_range(-0.014,0.014),0)).normalized()
	if weapon<2:
		var contact := trace(muzzle,muzzle+dir*150,[pilot.get_rid()])
		var point: Vector3 = contact.get("position",muzzle+dir*150)
		beam(muzzle,point,COLORS[weapon],0.08 if weapon==0 else 0.019,0.09)
		if contact:
			burst(point,COLORS[weapon],0.23)
			damage(contact.collider,9 if weapon==0 else 14)
	elif weapon==2:
		launch(muzzle,dir*36,weapon,pilot)
	else:
		var flight := clampf(muzzle.distance_to(target)/23,0.22,2.2)
		var v := (target-muzzle).limit_length(51)/flight+Vector3.UP*9*flight
		launch(muzzle,v,weapon,pilot)

func launch(origin,velocity,kind,owner_actor):
	if kind<0:
		audio.play(5)
	var orb := glow(Color("ff3040") if kind<0 else COLORS[kind],0.26)
	orb.position = origin
	shots.append({"orb":orb,"v":velocity,"kind":kind,"exclude":[owner_actor.get_rid()],"life":4.0})

func fly(s,dt):
	var start: Vector3 = s.orb.position
	var finish: Vector3 = start+s.v*dt
	if s.kind==3:
		finish.y -= 9*dt*dt
		s.v.y -= 18*dt
	var excluded: Array[RID] = []
	excluded.assign(s.exclude)
	var contact := trace(start,finish,excluded)
	s.life -= dt
	s.orb.position = contact.get("position",finish)
	beam(start,s.orb.position,Color("ff4532") if s.kind<0 else COLORS[s.kind],0.065,0.09)
	if contact or s.life<=0:
		var p: Vector3 = s.orb.position
		burst(p,Color("ff883d"),1.1 if s.kind<0 else 4.2)
		if s.kind<0:
			if contact.get("collider")==pilot:
				hurt(18)
		else:
			var radius := 4.4 if s.kind==2 else 6.2
			for e in enemies.duplicate():
				var dist := p.distance_to(e.position+Vector3.UP)
				if dist<radius:
					damage(e,(185 if s.kind==2 else 125)*(1-0.75*dist/radius))
		shots.erase(s)
		s.orb.queue_free()

func damage(actor,amount):
	# `in` on the typed enemies array logs an error for non-CharacterBody3D
	# colliders (containers, terrain), which hitscan fire checks often.
	if actor is CharacterBody3D and actor in enemies:
		hit = 0.14
		actor.take_damage(amount)
		if actor.health<=0:
			kills += 1
			burst(actor.position+Vector3.UP,Color("ffb149"),2.7)
			enemies.erase(actor)
			actor.queue_free()

func glow(color: Color,size: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	node.material_override = mat
	node.mesh = SphereMesh.new()
	node.scale = Vector3.ONE*size
	add_child(node)
	return node

func beam(a,b,color,width,time):
	if a.distance_to(b)<0.001:
		return
	var line := glow(color,width)
	line.mesh = BoxMesh.new()
	line.position = (a+b)/2
	line.look_at(b,Vector3.RIGHT if absf(a.direction_to(b).y)>0.99 else Vector3.UP)
	line.scale.z = a.distance_to(b)
	var tween := line.create_tween()
	tween.tween_property(line,"scale",Vector3(0.001,0.001,line.scale.z),time)
	tween.tween_callback(line.queue_free)

func burst(p,color,size):
	var sphere := glow(color,size*0.2)
	sphere.position = p
	var tween := sphere.create_tween()
	tween.tween_property(sphere,"scale",Vector3.ONE*size,0.08)
	tween.tween_property(sphere,"scale",Vector3.ONE*0.01,0.14)
	tween.tween_callback(sphere.queue_free)
	if size>1:
		audio.play(4)
		for i in 12:
			beam(p,p+Vector3(randf_range(-1,1),randf(),randf_range(-1,1))*size,color,0.067,0.29)







