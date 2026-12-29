extends Node3D
## A metre-scale, +Z facing figure. Only the joint nodes move. Each pose can
## be sampled independently, including when baking the three clips to GLB.
const Tissue = preload("res://addons/character_forge/runtime/scripts/alien/tissue.gd")
const H := Tissue.HIDE
const C := Tissue.SHELL
const B := Tissue.BONE
const L := Tissue.LIGHT
const D := Tissue.DARK
const SPIKE := Tissue.SPIKE
const PLATE := Tissue.PLATE
const TUBE := Tissue.TUBE
const MUSCLE := Tissue.MUSCLE
const CLIPS := {"Idle": 3.2, "Travel": 1.2, "Strike": 0.95}
const BIPED := 0
const INSECT := 1
const QUAD := 2
const SERPENT := 3
var skin: Tissue
var v: Dictionary
var form: int
var mass: float
var root_height: float
var trunk: Node3D
var head: Node3D
var jaws: Array[Node3D] = []
var limbs: Array[Dictionary] = []
var arms: Array[Dictionary] = []
var tail: Array[Node3D] = []
var joints: Array[Node3D] = []
var origin := Vector3.ZERO
var length_step: float


func _joint(parent: Node3D, title: String, pos := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.name = title
	node.position = pos
	parent.add_child(node, true)
	joints.append(node)
	return node


func _part(node: Node3D, a: Vector3, b: Vector3, r: float, kind: int,
		bend := Vector3.ZERO, depth := 1.0, profile := MUSCLE, ribs := 0) -> MeshInstance3D:
	return skin.strand(node, a, b, r, kind, bend, depth, profile, ribs)


func build(values: Dictionary, coarse := false) -> void:
	v = values.duplicate(true)
	form = v.form
	mass = v.mass
	skin = Tissue.new(v.colors)
	skin.coarse = coarse
	scale = Vector3.ONE * v.scale
	root_height = [1.06, 0.79, 0.88, 0.2][form]
	if form != SERPENT:
		root_height *= v.reach
	origin = Vector3(0, root_height, 0.65 if form == SERPENT else 0.0)
	trunk = _joint(self, "Thorax", origin)
	match form:
		BIPED: _upright()
		INSECT: _arthropod()
		QUAD: _hound()
		SERPENT: _cobra()
	_skull()
	if form != SERPENT:
		var rows := [1, 3, 2][form] as int
		for row in rows:
			for sign_value: float in [-1.0, 1.0]:
				_leg(sign_value, row)
	if form != INSECT:
		_tail()
	pose("Idle", 0.0)


func _upright() -> void:
	_part(trunk, Vector3(0,-0.14,0), Vector3(0,0.33,-0.04), 0.2*mass, H, Vector3.ZERO, 0.78, MUSCLE, 7)
	_part(trunk, Vector3(0,0.08,0), Vector3(0,0.8,-0.04), 0.326*mass, H, Vector3(0,0,-0.06), 0.65, Vector4(0.35,0.77,1.56,0.21))
	_part(trunk, Vector3(0,0.59,-0.09), Vector3(0,0.88,0.18), 0.136*mass, H, Vector3(0,0.06,-0.05), 1.0, TUBE, 7)
	for s: float in [-1.0,1.0]:
		var x := s * mass
		_part(trunk, Vector3(0.02*x,0.36,0.09), Vector3(0.32*x,0.7,-0.07), 0.133*mass, C, Vector3(-0.03*x,0.07,0.065), 0.65, PLATE)
		_part(trunk, Vector3(0.12*x,0.08,-0.1), Vector3(0.34*x,0.68,-0.1), 0.14*mass, C, Vector3(-0.02*x,0,-0.09), 0.62)
		for i in 5:
			var y := 0.12 + i*0.068
			_part(trunk, Vector3(0.018*x,y,0.132*mass), Vector3(x*(0.17+i*0.023),y+0.13,-0.08), 0.043, C, Vector3(0.055*x,0,0.031), 1.23, PLATE)
		_part(trunk, Vector3(0.13*x,-0.13,0.09), Vector3(0.25*x,0.18,-0.05), 0.093*mass, C, Vector3(0.03*x,0.0,0.02), 0.8)
		_arm(s, Vector3(0.315*x,0.58,0.0))
	_dorsal(Vector3(0,0.19,-0.2), Vector3(0,0.72,-0.2), 6)
	head = _joint(trunk, "Cranium", Vector3(0,0.82,0.17))


func _arthropod() -> void:
	_part(trunk, Vector3(0,0,-0.58), Vector3(0,0.09,0.58), 0.285*mass, H, Vector3.ZERO, 0.83, MUSCLE, 9)
	_part(trunk, Vector3(0,0,-0.24), Vector3(0,0.17,-1.17), 0.36*mass, C, Vector3(0,0.15,0), 0.91, PLATE, 7)
	_part(trunk, Vector3(0,0.16,-0.87), Vector3(0,0.02,-1.36), 0.076, B, Vector3(0,-0.1,0), 1.0, SPIKE)
	_part(trunk, Vector3(0,0,0.19), Vector3(0,0.51,0.59), 0.23*mass, C, Vector3(0,0.06,-0.04), 0.9, MUSCLE, 4)
	for s: float in [-1.0,1.0]:
		_arm(s, Vector3(s*0.16*mass,0.24,0.38))
		for i in 5:
			_part(trunk, Vector3(s*0.17*mass,0.09,0.36-i*0.15), Vector3(s*0.29*mass,0.04,0.17-i*0.15), 0.09, C, Vector3(0,0.08,0), 0.68, PLATE)
		_part(trunk, Vector3(s*0.055,0.09,0.03), Vector3(s*0.47,0.28,-1.05), 0.166, C, Vector3(s*0.08,0.19,0), 0.39, PLATE)
	_dorsal(Vector3(0,0.35,-0.76), Vector3(0,0.26,0.27), 6)
	head = _joint(trunk, "Cranium", Vector3(0,0.45,0.57))


func _hound() -> void:
	_part(trunk, Vector3(0,0,-0.85), Vector3(0,0.08,0.83), 0.32*mass, H, Vector3(0,-0.055,0), 1.13, MUSCLE, 8)
	_part(trunk, Vector3(0,0.07,-0.71), Vector3(0,0.13,0.72), 0.26*mass, C, Vector3(0,0.11,0), 0.76, TUBE, 8)
	_part(trunk, Vector3(0,0.1,0.38), Vector3(0,0.21,0.98), 0.265*mass, H, Vector3(0,0.11,0), 1.05, TUBE, 5)
	for s: float in [-1.0,1.0]:
		for z: float in [-0.55,0.51]:
			_part(trunk, Vector3(s*0.19*mass,-0.2,z), Vector3(s*0.18*mass,0.34,z-0.1), 0.2*mass, C, Vector3(0.06*s,0,0), 1.26)
		for i in 6:
			var z := 0.55-i*0.155
			_part(trunk, Vector3(0,0.24*mass,z), Vector3(s*0.32*mass,-0.13,z-0.16), 0.102, C, Vector3(0.1*s,0.06,0), 0.68, PLATE)
	_dorsal(Vector3(0,0.22,-0.65), Vector3(0,0.28,0.74), 10)
	head = _joint(trunk, "Cranium", Vector3(0,0.17,0.92))


func _cobra() -> void:
	var top := Vector3(0,1.36*v.reach,0.19)
	var mid := Vector3(0,top.y*0.52,-0.23)
	_part(trunk, Vector3(0,-0.04,-0.24), mid, 0.2*mass, H, Vector3(0,0.01,0.26), 1.0, TUBE, 10)
	_part(trunk, mid-Vector3.UP*0.13, top, 0.192*mass, C, Vector3(0,0.07,-0.1), 0.92, TUBE, 11)
	for s: float in [-1.0,1.0]:
		var fan: float = (0.29 + 0.15*v.spines) * s * mass
		_part(trunk, mid-Vector3.UP*0.12, top+Vector3(fan,0.05,-0.38), 0.2*mass, C, Vector3(0,0.03,-0.07), 0.42, PLATE, 7)
		for i in 6:
			var pos := mid.lerp(top, 0.11*i)
			var end := Vector3(fan*(0.74+0.08*i), pos.y+0.31, -0.27)
			_part(trunk, pos, end, 0.046, B, Vector3(0,0.055,0.01), 0.75, SPIKE)
			_part(trunk, pos.lerp(end,0.6), pos.lerp(end,0.88), 0.012, L, Vector3(0,0.04,0.012))
	head = _joint(trunk, "Cranium", top)


func _dorsal(a: Vector3, b: Vector3, count: int) -> void:
	for i in count:
		var p := a.lerp(b, float(i)/count)
		var height: float = (0.18 + 0.14*sin(i*PI/count))*v.spines
		var rise := Vector3(0,0.65,-0.85) if form == BIPED else Vector3(0,1,-0.58)
		if v.crest != 0:
			var r := 0.045 if v.crest == 1 else 0.071
			_part(trunk,p,p+rise*height,r,B if v.crest == 1 else C,Vector3(0,0.04,0.03),1.0,SPIKE)
		for s: float in [-1.0,1.0]:
			var start := p + Vector3(s*0.065,0,0)
			_part(trunk,start,start+rise*0.105,0.034,C)
			_part(trunk,start+rise*0.08,start+rise*0.12,0.014,L)


func _skull() -> void:
	head.scale = Vector3.ONE * v.skull * [1.0, 0.94, 1.25, 1.1][form]
	var breadth: float = [0.145,0.224,0.164,0.18][v.head]
	var snout: float = [0.375,0.21,0.25,0.31][v.head]
	_part(head,Vector3(0,0.05,-0.19),Vector3(0,-0.035,snout),breadth,H,Vector3(0,0.035,0),0.83)
	_part(head,Vector3(0,0.07,-0.32),Vector3(0,0.01,snout+0.025),breadth*1.08,C,Vector3(0,0.064,0),0.71,Vector4(0.05,1.14,1.55,0.12),3)
	_part(head,Vector3(0,0.18,-0.25),Vector3(0,0.01,snout+0.042),0.047,B,Vector3(0,0.071,0),0.62,PLATE)
	_part(head,Vector3(0,-0.058,0.02),Vector3(0,-0.1,snout*0.88),0.092,D,Vector3.ZERO,0.62)
	for s: float in [-1.0,1.0]:
		var side := breadth*s
		var cheek := Vector3(side*0.81,0.012,0.05)
		# Independent skull features below the interchangeable crest.
		match int(v.head):
			0:
				_part(head,cheek,Vector3(0.034*s,-0.04,0.515),0.047,C,Vector3(0.012*s,0.018,0),0.62,SPIKE)
				_part(head,cheek,Vector3(s*0.214,-0.32,-0.19),0.019,H,Vector3(0.095*s,-0.082,0),1.0,SPIKE)
			1:
				_part(head,Vector3(0,0.091,0.065),Vector3(s*0.418,0.126,0.042),0.102,C,Vector3(0,0,-0.052),1.1,PLATE,3)
				_part(head,Vector3(0.175*s,0.11,0.102),Vector3(0.35*s,0.12,0.092),0.017,L,Vector3(0,0,0.022))
				_part(head,cheek,Vector3(0.31*s,-0.275,0.28),0.039,B,Vector3(0.11*s,-0.04,0),1.0,SPIKE)
			2:
				_part(head,Vector3(0,0.105,0.121),Vector3(s*0.08,0.253,-0.158),0.054,C,Vector3(0,0.029,0.044),0.81,PLATE)
			3:
				_part(head,Vector3(0.03*s,0.07,-0.13),Vector3(s*0.177,0.074,0.36),0.119,C,Vector3(0,0.06,0),0.75,PLATE,4)
				_part(head,cheek,Vector3(0.13*s,-0.012,0.47),0.048,B,Vector3(0.088*s,-0.115,0),1.0,SPIKE)
		_part(head,Vector3(side*0.19,0.012,snout),Vector3(side*1.18,0.14,-0.19),0.068,C,Vector3(side*0.19,0.027,0),0.79,PLATE)
		_part(head,Vector3(side*0.3,-0.06,snout*0.8),Vector3(side*1.1,-0.092,-0.12),0.061,C,Vector3(side*0.19,-0.004,0),0.9,PLATE,3)
		for j in int(v.pairs):
			var p := Vector3(side*(0.55+0.19*j),0.043+0.019*j,snout*0.817-0.054*j)
			var q := p + Vector3(s*0.05,0.023,-0.045)
			_part(head,p,q,0.029,D)
			_part(head,p+Vector3(s*0.009,0.005,0.018),q+Vector3(s*0.014,0,0.015),0.013,L)
		for i in 3:
			_part(head,cheek+Vector3(0,-0.025*i,0),cheek+Vector3(0.055*s,-0.038*i,-0.14),0.026,B,Vector3(s*0.04,0,0),0.62,PLATE)
		var jaw := _joint(head,"Mandible",cheek-Vector3.UP*0.061)
		jaws.append(jaw)
		var tip := Vector3(-side*0.74,-0.097,snout*0.96)
		_part(jaw,Vector3.ZERO,tip,0.055,C,Vector3(0.022*s,-0.046,0),1.07,SPIKE)
		_part(jaw,tip*0.57,tip+Vector3(0,0.063,0.025),0.029,B,Vector3(s*0.018,-0.045,0),1.0,SPIKE)
		for i in 4:
			var p := Vector3(s*0.046*(1.0-i*0.14),-0.034,snout*(0.5+0.107*i))
			_part(head,p,p+Vector3(0,-0.07+i*0.009,0.018),0.016,B,Vector3(0,0,0.009),1.0,SPIKE)
		var root := Vector3(side*0.66,0.103,-0.012)
		var horn: float = v.spines
		match int(v.crest):
			1:
				for j in 5:
					var p := root + Vector3(0,0,-j*0.04)
					_part(head,p,p+Vector3(s*(0.16-j*0.018),0.12+j*0.021,-0.32)*horn,0.033,B,Vector3(0,0.04,0),1.0,SPIKE)
			2:
				_part(head,root,root+Vector3(s*0.16,0.27,-0.41)*horn,0.071,B,Vector3(s*0.095,0.02,0),0.87,SPIKE,6)
			3:
				for j in 5:
					var tip_pos := Vector3(s*(0.35-j*0.037),0.02+0.083*j,-0.23)
					_part(head,root,root+tip_pos*horn,0.062,C,Vector3(0,0.04,0),0.52,PLATE)
		if form == INSECT:
			_part(head,root,root+Vector3(0.31*s,0.38,0.34),0.018,H,Vector3(0,0.11,-0.04),1.0,SPIKE)


func _arm(s: float, socket: Vector3) -> void:
	var insect := form == INSECT
	var upper := _joint(trunk,"Shoulder", socket)
	var elbow := Vector3(s*0.275,0.16,0.435) if insect else Vector3(s*0.118,-0.4,-0.141)
	elbow *= v.reach
	var fore := _joint(upper,"Elbow",elbow)
	arms.append({"upper":upper,"fore":fore,"side":s})
	var wrist := Vector3(s*0.045,-0.46,0.23) if insect else Vector3(s*0.012,-0.37,0.252)
	wrist *= v.reach
	_part(upper,-elbow*0.22,elbow*1.09,0.111*mass,H,Vector3.ZERO,0.89,MUSCLE,4)
	_part(upper,elbow*0.48,Vector3(s*0.063,0.174,-0.12),0.143*mass,C,Vector3(0.056*s,0.03,0),1.17,PLATE)
	if not insect:
		_part(upper,Vector3(-s*0.13,0.016,0),Vector3(s*0.144,-0.08,-0.01),0.138*mass,H,Vector3.ZERO,1.15)
		for j in 3:
			var p := Vector3(0,0.11-j*0.068,0.054)
			_part(upper,p,p+Vector3(s*0.22,-0.04,-0.16),0.065*mass,C,Vector3(s*0.026,0.038,0.068),0.64,PLATE)
			_part(upper,p+Vector3(0,0,0.052),p+Vector3(s*0.134,0,0.024),0.012,L)
		if v.crest in [1,2]:
			_part(upper,Vector3.ZERO,Vector3(0.225*s,0.214,-0.21)*v.spines,0.077,C,Vector3(s*0.051,0.016,0),0.75,SPIKE)
	_part(upper,elbow*0.37,elbow,0.05,C,Vector3(0.056*s,0,0),1.0,PLATE)
	_part(fore,-wrist*0.1,wrist*1.05,0.086*mass,H,Vector3.ZERO,0.95,Vector4(0.67,1.2,1.06,0.26),7)
	_part(fore,-wrist*0.26,wrist*0.97,0.109*mass,C,Vector3(0.047*s,0.01,0.015),0.81,PLATE)
	_part(fore,wrist*0.32,Vector3(s*0.092,0.185,-0.26),0.061,B,Vector3(0.05*s,0,0.04),0.78,SPIKE)
	if insect:
		_part(fore,wrist*0.54,wrist+Vector3(-s*0.245,-0.22,-0.34),0.071,B,Vector3(s*0.01,-0.139,0.092),0.52,SPIKE)
		for i in 4:
			var p := wrist*(0.48+i*0.135)
			_part(fore,p,p+Vector3(-0.025*s,-0.043,-0.133),0.019,B,Vector3.ZERO,1.0,SPIKE)
	else:
		_part(fore,wrist*0.87,wrist+Vector3(0,-0.161,0.052),0.077,C,Vector3.ZERO,0.76)
		for i in 4:
			var p := wrist+Vector3(s*0.018,-0.093,0.047*i-0.035)
			var q := p+Vector3(-s*0.038,-0.124,0.027)
			_part(fore,p,q,0.024,H,Vector3(0.024*s,0,0),1.0,TUBE,3)
			_part(fore,q,q+Vector3(-0.049*s,-0.07,-0.028),0.021,B,Vector3(0,-0.016,0),1.0,SPIKE)


func _leg(s: float, row: int) -> void:
	var bug := form == INSECT
	var rear := form == QUAD and row == 1
	var z := 0.0
	if bug:
		z = (1-row)*0.342
	elif form == QUAD:
		z = -0.52 if rear else 0.52
	var hip := Vector3(s*mass*(0.14 if form == BIPED else 0.216),0,z)
	var foot := Vector3(hip.x+0.11*s,0.075,z+(-0.21 if rear else 0.08))
	var bend := Vector3(s*0.21,0,1 if form == BIPED or rear else -1)
	var width := (0.07 if bug else 0.131)*mass
	if bug:
		foot = Vector3(s*(1.18-absf(z)*0.71)*v.reach,0.05,z*2.53)
		bend = Vector3(0.31*s,1,0)
	var heel := Vector3(0,0.208,-0.17) if not bug else Vector3(-s*0.06,0.18,0)
	if form == QUAD and not rear:
		heel.z = -0.04
	heel *= v.reach
	var upper := _joint(self,"Femur")
	var lower := _joint(self,"Tibia")
	var ankle := _joint(self,"Tarsus")
	var span := (origin+hip).distance_to(foot+heel)
	var length := span*(0.78 if bug else 0.635)
	limbs.append({"hip":hip,"foot":foot,"heel":heel,"bend":bend,"length":length,
		"upper":upper,"lower":lower,"ankle":ankle,"phase":0.5*((row+int(s>0))%2)})
	for segment: Node3D in [upper,lower]:
		var axis := Vector3.DOWN * length
		var r := width*(1.19 if segment == upper else 0.76)
		_part(segment,-axis*0.13,axis*1.1,r,H,Vector3.ZERO,1.05,Vector4(0.32,1.23,1.01,0.23) if bug else MUSCLE,5)
		if not bug:
			for j in 3:
				var p := axis*(0.17+0.176*j)
				_part(segment,p+Vector3(-0.42*s*r,0,0.51*r),p+axis*0.317+Vector3(0.84*s*r,0,0.36*r),0.33*r,C,Vector3(0,0,0.54*r),0.81,PLATE)
		else:
			_part(segment,axis*0.18,axis*0.87,r*0.39,C,Vector3(0,0.018,r*0.91),1.0,SPIKE)
		_part(segment,Vector3(s*r*0.23,0.025,0),axis*0.94,r*0.89,C,Vector3(s*r*0.39,0,0.024),0.93,PLATE)
		_part(segment,axis*0.14,axis*0.8,r*0.22,B,Vector3(s*r*0.94,0,-r*0.08),1.0,SPIKE)
	_part(lower,Vector3(0,0.116,0),Vector3(0,-0.13,0),width*(1.19 if bug else 0.89),C)
	if bug:
		_part(lower,Vector3.ZERO,Vector3(0.121*s,0.182,-0.006),width*0.78,B,Vector3.ZERO,1.0,SPIKE)
	_part(ankle,heel*1.27,-heel*0.17,width*0.58,C,Vector3.ZERO,1.0,TUBE,5)
	_part(ankle,heel*0.9,heel+Vector3(s*0.066,0.086,-0.116),width*0.35,B,Vector3.ZERO,1.0,SPIKE)
	for i in range(-1,2):
		var tip := Vector3(i*width*0.75,0.017-foot.y,0.22-0.055*absi(i))
		if bug:
			tip = Vector3(s*0.14,0.013-foot.y,i*0.063)
		_part(ankle,Vector3.ZERO,tip*0.78,width*0.33,H,Vector3(0,0.016,0),1.0,TUBE)
		_part(ankle,tip*0.52,tip,width*0.27,B,Vector3(0,0.017,0),1.0,SPIKE)


func _tail() -> void:
	var snake := form == SERPENT
	var count := 32 if snake else 13
	length_step = (0.137 if snake else 0.102)*v.tail
	for i in count:
		var joint := _joint(self,"Vertebra")
		tail.append(joint)
		var r := _radius(float(i)/count)
		var axis := Vector3.FORWARD*length_step
		_part(joint,-axis*0.28,axis*1.36,r,H,Vector3.ZERO,1.0,TUBE)
		_part(joint,Vector3.UP*r*0.29-axis*0.39,axis*1.48+Vector3.UP*r*0.28,r*1.01,C,Vector3.UP*r*0.1,0.8,Vector4(0.53,1.48,1.1,0.26))
		if i%2 == 0 and v.crest != 0:
			_part(joint,Vector3.UP*r*0.79,Vector3(0,1.7*r*v.spines,-0.15),r*0.34,B,Vector3.ZERO,1.0,SPIKE)
		if i == count-1:
			_part(joint,Vector3.ZERO,axis*2.15,0.045,B,Vector3.UP*0.06,1.0,SPIKE)


func _radius(t: float) -> float:
	return (0.021 + (0.165 if form == SERPENT else 0.093) * (1.0-t*t))*mass


func pose(clip: String, seconds: float, steps: Array[Vector3] = []) -> void:
	var cycle := TAU*seconds/float(CLIPS[clip])
	var walk := clip == "Travel"
	var strike := pow(sin(cycle*0.5), 8.0) if clip == "Strike" else 0.0
	var sway := sin(cycle)
	var bounce := 0.044*absf(sway) if walk else 0.017*sway
	var delta := Vector3(0.046*sway if walk else 0.0, bounce-0.08*strike,0.135*strike)
	if form == SERPENT:
		delta = Vector3(0.23*sway if walk else 0.031*sway,0,0)
	trunk.position = origin + delta
	trunk.rotation = Vector3(0.029*sway+strike*(0.69 if form == SERPENT else 0.28),sway*(0.11 if walk else 0.035),-sway*0.027)
	head.rotation = Vector3(-trunk.rotation.x-0.068*cos(cycle),-0.14*sway,0.029*sway)
	for i in jaws.size():
		jaws[i].rotation = Vector3(0.08+strike*0.49, (1 if i else -1)*(0.065+strike*0.52),0)
	for arm in arms:
		var swing: float = -arm.side * cos(cycle) * (0.46 if walk else 0.039)
		arm.upper.rotation.x = swing - strike * (0.79 if form == BIPED else -0.29)
		arm.fore.rotation.x = -0.09*sway - strike*0.41
	for leg in limbs:
		var phase: float = fposmod(cycle/TAU+leg.phase,1.0)
		var foot: Vector3 = leg.foot
		if not steps.is_empty():
			foot += steps[roundi(leg.phase*2)]
		elif walk:
			# Constant ground speed during stance, a raised return arc during swing.
			foot.z += (absf(phase*2.0-1.0)-0.5)*0.48*v.reach
			foot.y += maxf(0,-sin(phase*TAU))*0.141*v.reach
		var hip: Vector3 = trunk.transform*leg.hip
		var target: Vector3 = foot+leg.heel
		var dir := hip.direction_to(target)
		var distance := hip.distance_to(target)
		var normal: Vector3 = leg.bend.slide(dir).normalized()
		var rise := sqrt(maxf(0,leg.length*leg.length-distance*distance*0.25))
		var knee := (hip+target)*0.5+normal*rise
		_link(leg.upper, hip, knee)
		_link(leg.lower, knee, target)
		leg.ankle.position = foot
	var pos := origin+delta
	if form == QUAD:
		pos += Vector3(0,0.086,-0.6)
	for i in tail.size():
		var t := float(i)/tail.size()
		var angle := 0.45*sin(5*t-cycle) + 0.3
		var incline := -0.59+0.78*t+0.16*cos(cycle-3*t)
		if form == SERPENT:
			angle = 1.41*sin(t*TAU*1.35-cycle*(1.0 if walk else 0.0))+0.12*sway
			incline = -0.038*t
			pos.y = _radius(t)*0.96
		var item := tail[i]
		item.position = pos
		item.rotation = Vector3(incline,angle,0)
		pos -= item.basis.z*length_step


func _link(node: Node3D, start: Vector3, end: Vector3) -> void:
	var up := end.direction_to(start)
	var right := up.cross(Vector3.BACK).normalized()
	node.transform = Transform3D(Basis(right,up,right.cross(up)),start)


## Bake only articulated nodes, keeping the materials on the actual surfaces.
func export_glb(path: String) -> Error:
	var player := AnimationPlayer.new()
	add_child(player)
	var library := AnimationLibrary.new()
	player.add_animation_library("",library)
	for clip in CLIPS:
		var anim := Animation.new()
		anim.length = CLIPS[clip]
		if clip != "Strike":
			anim.loop_mode = Animation.LOOP_LINEAR
		var frames := ceili(anim.length*24)
		for node in joints:
			for kind in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]:
				var track := anim.add_track(kind)
				anim.track_set_path(track,get_path_to(node))
		for i in frames+1:
			var time := anim.length*i/frames
			pose(clip,time)
			for j in joints.size():
				anim.position_track_insert_key(j*2,time,joints[j].position)
				anim.rotation_track_insert_key(j*2+1,time,joints[j].quaternion)
		library.add_animation(clip,anim)
	pose("Idle",0)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	state.bake_fps = 24
	var result := doc.append_from_scene(self,state)
	if result == OK:
		result = doc.write_to_filesystem(state,path)
	player.free()
	return result
