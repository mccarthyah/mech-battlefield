extends SceneTree

const Gait = preload("res://gait.gd")

func _initialize():
	run.call_deferred()

func feet(actor) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var model = actor.model
	if actor.recipe.kind=="alien":
		for leg in model.limbs:
			result.append(leg.ankle.global_position)
	else:
		var rig: Skeleton3D = model.skeleton
		for leg in model.walk_legs:
			result.append(rig.global_transform * rig.get_bone_global_pose(rig.find_bone(leg.bones[2])).origin)
	return result

func measure(actor, velocity: Vector3):
	var origin: Vector3 = actor.position
	actor.rotation.y = 0
	var previous: Array[Vector3] = []
	var worst := 0.0
	var count := 0
	var step := velocity/60
	for i in 100:
		actor.position += step
		Gait.update(actor,step,1.0/60)
		var current := feet(actor)
		for j in previous.size():
			var model = actor.model
			var rest: float = model.limbs[j].foot.y if actor.recipe.kind=="alien" else model.walk_legs[j].joints[2].y - model.walk_drop
			var floor_height: float = rest * model.scale.y
			if current[j].y <= floor_height+0.0001 and previous[j].y <= floor_height+0.0001:
				worst = maxf(worst,previous[j].distance_to(current[j]))
				count += 1
		previous = current
	print(actor.name," ",velocity," contacts ",count," max slip ",worst)
	actor.position = origin
	Gait.update(actor,Vector3.ZERO,1.0/60)
	return count>10 and worst<0.002 and not actor.has_meta("stride_phase")

func run():
	var game = load("res://battle.tscn").instantiate()
	root.add_child(game)
	var ok := true
	for speed in [1.5,6.0,9.9,-6.0]:
		ok = measure(game.pilot,Vector3.BACK*speed) and ok
	ok = measure(game.pilot,Vector3.RIGHT*6) and ok
	for wave in 3:
		for actor in [game.enemies[0],game.enemies[1]]:
			ok = measure(actor,Vector3.BACK*actor.speed) and ok
		if wave<2:
			for e in game.enemies:
				e.free()
			game.enemies.clear()
			game.next_wave()
	quit(0 if ok else 1)
