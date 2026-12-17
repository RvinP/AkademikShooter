extends "res://singularity.gd"

const LIFETIME := 2.4
const COOLDOWN := 3.5
const REACH := 10.0
var ready_at := 0.0
var queued := false

func advance(game, delta: float) -> void:
	if queued:
		queued = false
		if game.elapsed >= ready_at:
			_fire(game)
	if not visible:
		return
	var age: float = game.elapsed + COOLDOWN - ready_at
	var collapse := age + delta >= LIFETIME - 0.00001
	pose(clampf(age/LIFETIME,0.0,1.0),game.camera.global_position)
	var kills: int = game.swarm.pull(position,delta,collapse)
	if kills:
		game.hit_time = 0.2
		game._advance_wave()
	if not collapse:
		return
	hide()
	game.sound.play("heavy")
	if game.hunt.boss:
		var target: Vector3 = game.hunt.boss.target()
		if position.distance_squared_to(target) <= 64 and game.swarm.routes.clear(position,target):
			game.hunt.apply_hit(20)
			game.hit_time = 0.3

func _fire(game) -> void:
	var eye: Vector3 = game.camera.global_position
	var direction: Vector3 = -game.camera.global_basis.z
	var reach := REACH
	if direction.y < -0.01:
		reach = minf(reach,eye.y/-direction.y)
	var aim := eye + direction*reach
	aim.y = 1.1
	position = game.swarm.routes.landing(eye,aim)
	if position.distance_squared_to(eye) < 1.44:
		game._notice("Czarna dziura   /   Wyceluj dalej")
		return
	ready_at = game.elapsed + COOLDOWN
	game.sound.play("snare")
	game.sound.play("toll")
	show()
