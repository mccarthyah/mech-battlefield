extends Control
## On-screen touch controls for mobile web play.
##
## Layout (landscape): left virtual stick moves (push to the rim to sprint),
## dragging on the right side looks around, AIM is a hold button on the
## bottom right, and FIRE is a tap-to-toggle auto-fire button: tap it once
## and the mech keeps firing at weapon cooldown (tap again to stop), which
## frees the firing thumb to drag-look and aim. Dragging with the finger
## that tapped FIRE also steers while that finger stays down. Weapon 1-4,
## zoom +/- and pause buttons sit around the radar.
##
## The control forwards state into battle.gd through its setter / helper
## methods (set_touch_move, set_touch_fire, set_touch_aim, select_weapon,
## adjust_zoom, primary_action, toggle_pause) so the combat code never has
## to know about touch events.

const INK = Color("071726ed")
const ICE = Color("65f5ee")
const AMBER = Color("ffbc55")
const PAPER = Color("f5f6ed")
const DIM = Color("acc2ca")
const STICK_RADIUS := 62.0
const STICK_CAPTURE := 96.0

var game
var font := ThemeDB.fallback_font
var move_index := -1
var look_index := -1
var fire_index := -1
var aim_index := -1
var move_knob := Vector2.ZERO
var fire_knob := Vector2.ZERO
var last_position := {}
var drag_started := {}
var auto_fire := false

func _ready():
	# Input is handled in _input below, not via the GUI, so this overlay
	# must not swallow clicks/motion meant for the game.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(release_all)

func has_contacts() -> bool:
	return not last_position.is_empty()

func stage() -> Vector2:
	if size.x > 0 and size.y > 0:
		return size
	return get_viewport_rect().size

func is_touch_mode() -> bool:
	return game != null and game.has_method("is_touch_mode") and game.is_touch_mode()

func _process(_dt):
	if is_touch_mode():
		queue_redraw()

# --- Layout helpers (also used by the touch test) ---------------------------

func move_base() -> Vector2:
	var s := stage()
	return Vector2(118, s.y-118)

func sprint_center() -> Vector2:
	return move_base()+Vector2(0,-118)

func fire_center() -> Vector2:
	var s := stage()
	return Vector2(s.x-86, s.y-118)

func aim_center() -> Vector2:
	var s := stage()
	return Vector2(s.x-198, s.y-118)

func zoom_in_center() -> Vector2:
	var s := stage()
	return Vector2(s.x-46, s.y*0.40)

func zoom_out_center() -> Vector2:
	return zoom_in_center()+Vector2(0,58)

func pause_rect() -> Rect2:
	return Rect2(285,34,52,52)

func weapon_button_rect(index: int) -> Rect2:
	var s := stage()
	var x0 := s.x-205+index*54
	return Rect2(x0,190,46,46)

func primary_rect() -> Rect2:
	var s := stage()
	return Rect2(s.x*0.5-150,s.y-150,300,62)

func restart_rect() -> Rect2:
	var primary := primary_rect()
	return Rect2(primary.position+Vector2(0,78),primary.size)

# --- Input ------------------------------------------------------------------

# Input is handled in _input, not _gui_input. GUI delivery of
# InputEventScreenTouch/Drag to a Control is unreliable on the web export
# (especially with mouse emulation off), so a first version relying on
# _gui_input never received right-side look drags on mobile browsers.
# _input always receives every touch; claimed touches are marked handled
# so nothing downstream (the HUD mouse/keyboard path) double-acts, and
# unclaimed touches propagate normally. This node inherits the HUD's
# PROCESS_MODE_ALWAYS, so the buttons also work while paused.
func _input(event):
	if game == null:
		return
	if event is InputEventScreenTouch:
		game.use_touch()
		var handled := false
		if event.pressed and not event.canceled:
			last_position[event.index] = event.position
			drag_started.erase(event.index)
			handled = _touch_down(event.index,event.position)
		else:
			last_position.erase(event.index)
			drag_started.erase(event.index)
			handled = _touch_up(event.index)
		if handled:
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if not last_position.has(event.index):
			return
		var delta: Vector2 = event.position-last_position[event.index]
		if _touch_drag(event.index,event.position,delta):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and game.state != "live":
		# Menu buttons stay clickable with a mouse (touch laptops, previews).
		if _menu_press(event.position):
			get_viewport().set_input_as_handled()

func _menu_press(pos: Vector2) -> bool:
	if primary_rect().has_point(pos):
		game.primary_action()
		return true
	if game.state == "paused" and restart_rect().has_point(pos):
		release_all()
		game.restart()
		return true
	return false

func _touch_down(index: int, pos: Vector2) -> bool:
	if game.state != "live":
		return _menu_press(pos)
	if pause_rect().has_point(pos):
		release_all()
		game.toggle_pause()
		return true
	for i in 4:
		if weapon_button_rect(i).has_point(pos):
			game.select_weapon(i)
			queue_redraw()
			return true
	if pos.distance_to(zoom_in_center()) <= 34:
		game.adjust_zoom(-1)
		return true
	if pos.distance_to(zoom_out_center()) <= 34:
		game.adjust_zoom(1)
		return true
	if pos.distance_to(sprint_center()) <= 44:
		game.touch_sprint_toggle = not game.touch_sprint_toggle
		queue_redraw()
		return true
	if pos.distance_to(aim_center()) <= 52:
		aim_index = index
		game.set_touch_aim(true)
		queue_redraw()
		return true
	if pos.distance_to(fire_center()) <= 64:
		# Tap toggles auto-fire (continuous fire at weapon cooldown until
		# tapped again, paused, or the battle ends). fire_index is still
		# tracked so dragging with this finger aims while it stays down.
		fire_index = index
		fire_knob = Vector2.ZERO
		auto_fire = not auto_fire
		game.set_touch_fire(auto_fire)
		queue_redraw()
		return true
	if pos.distance_to(move_base()) <= STICK_CAPTURE:
		move_index = index
		_update_move(pos)
		return true
	if pos.x > stage().x*0.38:
		look_index = index
		queue_redraw()
		return true
	return false

func _touch_drag(index: int, pos: Vector2, relative: Vector2) -> bool:
	if index == move_index:
		last_position[index] = pos
		_update_move(pos)
		return true
	if index == look_index or index == fire_index or index == aim_index:
		# A free look thumb takes priority over FIRE, then AIM. Track each
		# contact separately so lifting one thumb cannot jump to another.
		var owner_index := look_index if look_index>=0 else (fire_index if fire_index>=0 else aim_index)
		var width := stage().x
		# Ignore thumb wobble on held buttons, but accumulate slow deliberate
		# movement from the initial press. Rebase on broken contact streams.
		var threshold := width * (0.003 if index == look_index else 0.01)
		if index != owner_index or relative.length() > width*0.24:
			last_position[index] = pos
			drag_started.erase(index)
		elif drag_started.has(index) or relative.length() > threshold:
			drag_started[index] = true
			last_position[index] = pos
			game.look_delta(relative.limit_length(width*0.10)*1280.0/width,game.touch_aim)
		if index == fire_index:
			var offset := pos-fire_center()
			if offset.length() > 22:
				offset = offset.normalized()*22
			fire_knob = offset
		queue_redraw()
		return true
	return false

func _touch_up(index: int) -> bool:
	var handled := false
	if index == move_index:
		move_index = -1
		move_knob = Vector2.ZERO
		game.set_touch_move(Vector2.ZERO)
		handled = true
	if index == fire_index:
		# Auto-fire intentionally persists after the finger lifts; it is
		# stopped by tapping FIRE again or by release_all() on any state
		# change away from "live" (pause / victory / defeat / restart).
		fire_index = -1
		fire_knob = Vector2.ZERO
		handled = true
	if index == aim_index:
		aim_index = -1
		game.set_touch_aim(false)
		handled = true
	if index == look_index:
		look_index = -1
		handled = true
	if handled:
		queue_redraw()
	return handled

func _update_move(pos: Vector2):
	var offset := pos-move_base()
	if offset.length() > STICK_RADIUS:
		offset = offset.normalized()*STICK_RADIUS
	move_knob = offset
	game.set_touch_move(offset/STICK_RADIUS)
	queue_redraw()

func release_all():
	last_position.clear()
	drag_started.clear()
	move_index = -1
	look_index = -1
	fire_index = -1
	aim_index = -1
	move_knob = Vector2.ZERO
	fire_knob = Vector2.ZERO
	auto_fire = false
	if game != null:
		game.touch_sprint_toggle = false
		game.set_touch_move(Vector2.ZERO)
		game.set_touch_fire(false)
		game.set_touch_aim(false)
	queue_redraw()

# --- Drawing ----------------------------------------------------------------

func text_centered(center: Vector2, text: String, px: int, tint: Color):
	var w := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(font,center+Vector2(-w*0.5,px*0.35),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func circle_button(center: Vector2, radius: float, label: String, active: bool, accent: Color, label_px := 16):
	draw_circle(center,radius,Color(0.02,0.08,0.14,0.55) if not active else Color(accent,0.35))
	draw_arc(center,radius,0,TAU,56,accent if active else Color(0.65,0.9,0.95,0.75),3.0,true)
	text_centered(center,label,label_px,PAPER)

func menu_button(rect: Rect2, label: String, accent: Color):
	draw_rect(rect,INK)
	draw_rect(rect,accent,false,3.0)
	draw_rect(Rect2(rect.position,Vector2(5,rect.size.y)),accent)
	text_centered(rect.get_center(),label,17,PAPER)

func _draw():
	if not is_touch_mode():
		return
	var s := stage()
	if s.x < s.y:
		var hint := "ROTATE DEVICE FOR BEST AIM"
		var hw := font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
		var rect := Rect2(s.x*0.5-hw*0.5-14,196,hw+28,34)
		draw_rect(rect,INK)
		draw_rect(rect,AMBER,false,2.0)
		text_centered(rect.get_center(),hint,15,AMBER)
	if game.state != "live":
		var label := "DEPLOY"
		if game.state == "paused":
			label = "RESUME"
		elif game.state in ["won","lost"]:
			label = "REDEPLOY"
		menu_button(primary_rect(),label,AMBER)
		if game.state == "paused":
			menu_button(restart_rect(),"RESTART",ICE)
		return
	# Left movement stick.
	var base := move_base()
	draw_circle(base,STICK_RADIUS,Color(0.02,0.08,0.14,0.45))
	draw_arc(base,STICK_RADIUS,0,TAU,56,Color(0.65,0.9,0.95,0.7),3.0,true)
	draw_line(base,base+move_knob,Color(0.4,0.95,0.94,0.8),3.0,true)
	var sprinting: bool = game.touch_move.length() > 0.92
	draw_circle(base+move_knob,26,ICE if move_index != -1 else Color(0.55,0.75,0.78,0.8))
	text_centered(base+Vector2(0,58),"MOVE",13,DIM)
	circle_button(sprint_center(),34,"RUN",game.touch_sprint_toggle or sprinting,AMBER,14)
	# Right side hold buttons. Dragging the FIRE finger steers the camera.
	var fire_accent: Color = game.COLORS[game.weapon]
	circle_button(fire_center(),54,"AUTO" if auto_fire else "FIRE",game.touch_fire,fire_accent,18)
	if fire_index != -1:
		draw_circle(fire_center()+fire_knob,14,Color(fire_accent,0.75))
	circle_button(aim_center(),42,"AIM",game.touch_aim,ICE,15)
	# Zoom and pause.
	circle_button(zoom_in_center(),24,"+",false,ICE,18)
	circle_button(zoom_out_center(),24,"-",false,ICE,18)
	var pr := pause_rect()
	draw_rect(pr,INK)
	draw_rect(pr,ICE,false,2.0)
	text_centered(pr.get_center(),"II",16,PAPER)
	# Weapon buttons and cooldown under the radar.
	var radar_x := s.x-101
	for i in 4:
		var rect := weapon_button_rect(i)
		var accent: Color = game.COLORS[i]
		var selected: bool = i == game.weapon
		draw_rect(rect,Color(accent,0.4) if selected else INK)
		draw_rect(rect,accent,false,3.0 if selected else 2.0)
		text_centered(rect.get_center(),str(i+1),18,PAPER if selected else DIM)
	text_centered(Vector2(radar_x,266),game.WEAPONS[game.weapon],14,fire_accent)
	draw_rect(Rect2(radar_x-70,274,140,6),Color("435864"))
	draw_rect(Rect2(radar_x-70,274,140*clampf(1-game.cooldown/game.DELAY[game.weapon],0,1),6),fire_accent)
	text_centered(Vector2(s.x*0.5,s.y-18),"DRAG RIGHT SIDE TO LOOK  -  TAP FIRE FOR AUTO-FIRE",13,Color(DIM,0.8))
