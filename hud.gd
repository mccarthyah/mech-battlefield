extends Control

const INK = Color("071726ed")
const ICE = Color("65f5ee")
const AMBER = Color("ffbc55")
const PAPER = Color("f5f6ed")
const DIM = Color("acc2ca")
var font := ThemeDB.fallback_font

func _input(event):
	get_parent().handle_input(event)

func label(p: Vector2, text: String, px := 15, tint := PAPER, center := false):
	if center:
		p.x -= font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x/2
	draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func plate(p: Vector2,s: Vector2,accent := ICE):
	draw_rect(Rect2(p,s),INK)
	draw_rect(Rect2(p,Vector2(4,s.y)),accent)

func _draw():
	var game = get_parent()
	var c := size*0.5
	var w := size.x
	var h := size.y
	var touch: bool = game.has_method("is_touch_mode") and game.is_touch_mode()
	if game.state=="ready":
		var p := Vector2(54,h*0.5-208)
		plate(p,Vector2(434,416))
		p += Vector2(28,0)
		label(p+Vector2(0,37),"07   /   K E S T R E L    B A S I N",15,ICE)
		label(p+Vector2(-3,110),"IRONFALL",66)
		label(p+Vector2(0,145),"Destroy three waves of aliens and war mechs.",16)
		draw_line(p+Vector2(0,169),p+Vector2(376,169),Color("435864"))
		var rows := [["W A S D   /   SHIFT","Move   /   Sprint"],["MOUSE   /   WHEEL","Look   /   Zoom"],["LMB   /   RMB","Fire   /   Aim"],["1   2   3   4","Select weapon"],["ESC","Pause"]]
		if touch:
			rows = [["LEFT STICK   /   RIM","Move   /   Sprint"],["DRAG RIGHT SIDE","Look   /   Zoom + -"],["FIRE BUTTON + DRAG","Fire   /   Aim while firing"],["AIM   /   1-4","Precision   /   Weapon"],["II BUTTON","Pause"]]
		elif game.using_pad:
			rows = [["LEFT STICK   /   L3","Move   /   Sprint"],["RIGHT STICK   /   D-PAD","Look   /   Zoom"],["RT   /   LT","Fire   /   Aim"],["LB   /   RB","Cycle weapons"],["START","Pause"]]
		for i in rows.size():
			label(p+Vector2(0,199+i*29),rows[i][0],14,ICE)
			label(p+Vector2(196,199+i*29),rows[i][1],15)
		draw_rect(Rect2(p+Vector2(0,342),Vector2(376,48)),AMBER)
		label(p+Vector2(188,373),"TAP DEPLOY" if touch else ("DEPLOY     /     A   OR   START" if game.using_pad else "DEPLOY     /     ENTER   OR   CLICK"),16,Color("132436"),true)
		return
	if game.flash>0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(1,0.1,0.03,game.flash*0.68))
	var radar := Vector2(w-101,102)
	draw_circle(radar,75,INK)
	draw_arc(radar,75,0,TAU,64,ICE,1.4,true)
	draw_arc(radar,37,0,TAU,48,Color("42616c"),1,true)
	for dir in [-1,1]:
		draw_line(radar,radar+Vector2(42*dir,-61),Color("42616c"))
	draw_circle(radar,4,ICE)
	for enemy in game.enemies:
		var offset: Vector3 = (enemy.position-game.pilot.position).rotated(Vector3.UP,-game.yaw)
		var tint := Color("ff735a") if enemy.recipe.kind=="mech" else Color("d3ff68")
		draw_circle(radar+Vector2(offset.x,offset.z).limit_length(70),3.6,tint)
		var head: Vector3 = enemy.position+Vector3.UP*2.48
		if game.camera.is_position_behind(head):
			continue
		var pos: Vector2 = game.camera.unproject_position(head)
		draw_rect(Rect2(pos-Vector2(19,3),Vector2(38,6)),INK)
		draw_rect(Rect2(pos-Vector2(18,2),Vector2(36*enemy.health/enemy.recipe.health,4)),tint)
	plate(Vector2(25,26),Vector2(248,68))
	label(Vector2(44,51),"KESTREL BASIN    /    %02d"%game.kills,14,ICE)
	label(Vector2(44,79),"WAVE  %d/3     •     %d HOSTILES"%[game.wave,game.enemies.size()],16)
	if game.delay>0:
		label(c-Vector2(0,95),"HULL REPAIR    /    NEXT WAVE IN %d"%ceili(3-game.delay),20,INK,true)
	# In touch mode the hull plate moves under the wave plate and the weapon
	# readout lives with the touch weapon buttons, to keep the thumbs clear.
	var hull_pos := Vector2(25,104) if touch else Vector2(25,h-98)
	plate(hull_pos,Vector2(268,72))
	label(hull_pos+Vector2(19,32),"VANGUARD    /    HULL   %03d"%game.pilot.health,16)
	for i in 25:
		draw_rect(Rect2(hull_pos.x+19+i*9.3,hull_pos.y+45,7,11),ICE if i*10<game.pilot.health else Color("435864"))
	var color: Color = game.COLORS[game.weapon]
	if not touch:
		plate(Vector2(w-330,h-98),Vector2(304,72),color)
		label(Vector2(w-311,h-67),"0%d   /   %s"%[game.weapon+1,game.WEAPONS[game.weapon]],18,color)
		draw_rect(Rect2(w-311,h-51,264,6),Color("435864"))
		draw_rect(Rect2(w-311,h-51,264*clampf(1-game.cooldown/game.DELAY[game.weapon],0,1),6),color)
	for i in 4:
		var dir := Vector2.RIGHT.rotated(i*PI/2)
		draw_line(c+dir*6,c+dir*16,INK,4)
		draw_line(c+dir*6,c+dir*16,PAPER,2)
		if game.hit>0:
			dir = dir.rotated(PI/4)
			draw_line(c+dir*9,c+dir*17,AMBER,3)
	draw_circle(c,2,color)
	if game.state!="live":
		draw_rect(Rect2(Vector2.ZERO,size),Color(0,0.04,0.1,0.55))
		plate(c-Vector2(235,82),Vector2(470,164))
		label(c-Vector2(0,12),{"paused":"PAUSED","won":"BASIN SECURED","lost":"MECH DOWN"}[game.state],38,PAPER,true)
		var prompt := "ESC   Resume      /      R   Restart" if game.state=="paused" else "R    /    REDEPLOY"
		if touch:
			prompt = "TAP RESUME   /   RESTART" if game.state=="paused" else "TAP REDEPLOY"
		elif game.using_pad:
			prompt = "START   Resume      /      Y   Restart" if game.state=="paused" else "A    /    REDEPLOY"
		label(c+Vector2(0,40),prompt,18,ICE,true)


