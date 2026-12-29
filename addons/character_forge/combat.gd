extends RefCounted
## Deterministic ground-plane simulation in metres. Presentation is external.
var pilot := Vector2.ZERO
var facing := Vector2.DOWN
var aim := Vector2.RIGHT
var units: Array[Vector2] = []
var hp: Array[float] = []
var time := 0.0
var stride := 0.0
var health := 120.0
var score := 0
var fire_delay := 0.0
var hurt_delay := 0.0
var hit := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var player_spec: Dictionary
var enemy_spec: Dictionary


func setup(player: Dictionary, enemy: Dictionary, count: int) -> void:
	player_spec = player
	enemy_spec = enemy
	health = player.get("health",100)
	rng.seed = 73513
	units.resize(count)
	hp.resize(count)
	for i in count:
		_spawn(i)


func _spawn(i: int) -> void:
	var angle := rng.randf_range(0,TAU)
	units[i] = pilot + Vector2.from_angle(angle) * rng.randf_range(5.0,12.0)
	hp[i] = enemy_spec.get("health",100)


func step(dt: float, movement: Vector2, target: Vector2, firing: bool) -> void:
	if health <= 0:
		return
	time += dt
	fire_delay -= dt
	hurt_delay -= dt
	if movement.length_squared() > 0:
		facing = movement.normalized()
		stride += dt
		pilot += movement.limit_length() * dt * float(player_spec.get("speed",4))
	if target.length_squared() > 0:
		aim = target.normalized()
	var shot := firing and fire_delay <= 0
	var nearest := 14.0
	var victim := -1
	var speed := float(enemy_spec.get("speed",4))
	for i in units.size():
		var delta := units[i] - pilot
		var distance := delta.length()
		if distance > 18:
			_spawn(i)
			continue
		if distance > 1:
			units[i] -= delta.normalized() * minf(speed*dt,distance-1)
		elif hurt_delay <= 0:
			health = maxf(0,health-6)
			hurt_delay = 0.5
		if shot:
			var along := delta.dot(aim)
			if along > 0 and along < nearest and absf(delta.cross(aim)) < 0.65:
				nearest = along
				victim = i
	if shot:
		hit = pilot + aim * nearest
		fire_delay = 0.1
		if victim >= 0:
			hp[victim] -= 85
			if hp[victim] <= 0:
				score += 1
				_spawn(victim)
