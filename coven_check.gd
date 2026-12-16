extends SceneTree

const Campus = preload("res://campus.gd")
const Coven = preload("res://coven.gd")
const CENTER := Vector3(0, 0, -5)

var coven := Coven.new()
var hits := 0

func _initialize() -> void:
	_exercise.call_deferred()

func _exercise() -> void:
	var campus := Campus.new()
	root.add_child(campus)
	root.add_child(coven)
	coven.setup(campus)
	coven.damage.connect(func(amount: int):
		assert(amount > 0)
		hits += 1)
	_stay(Vector3(0, 0, 10), 10)
	_stay(Vector3(7.7, 0, -5), 10)
	assert(hits == 0, "Outside and behind the gallery must be safe")
	_stay(CENTER, 1)
	var windup := coven._clock
	await process_frame
	await process_frame
	assert(coven._clock == windup and hits == 0, "No advancing while paused")
	_stay(CENTER, 3.5)
	assert(hits == 2 and coven._sign.get_shader_parameter("radius") == 0.0, "Active trap remains marked at the point of damage")
	_stay(CENTER, 5)
	assert(hits == 3, "Each spell hits once when standing still")
	_stay(Vector3(0, 0, 8), 1)
	_stay(CENTER, 1)
	_stay(CENTER + Vector3.BACK * 3, 2.5)
	_stay(CENTER, 4)
	_stay(CENTER + Vector3.UP, 0.6)
	_stay(CENTER, 1.4)
	assert(hits == 3, "Sidestep, leave the trap, jump the wave")
	_stay(CENTER, 1)
	_stay(Vector3(0, 0, 8), 3)
	assert(hits == 3 and not coven._effect.visible, "Leaving retires a pending cast")
	print("COVEN: 3 hits, 3 dodges, pause and shelter OK")
	quit()

func _stay(point: Vector3, seconds: float) -> void:
	for i in roundi(seconds * 30):
		coven.advance(1.0 / 30, point)
