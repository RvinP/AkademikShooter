extends SceneTree

const Boss = preload("res://sentinels.gd")
const Campus = preload("res://night_campus.gd")
const Routes = preload("res://swarm_routes.gd")
const STEP := 1.0 / 30.0
const START := Vector3(0, 0, 24)
const PLAYER := Vector3(0, 0, 32)

var routes: Routes
var failures := 0
var harm := 0
var cues: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _spawn(wave: int, spawn := START) -> Boss:
	var boss := Boss.new()
	root.add_child(boss)
	boss.setup(wave, spawn, routes)
	harm = 0
	cues.clear()
	boss.damage.connect(func(amount: int): harm += amount)
	boss.attack.connect(func(cue: String): cues.append(cue))
	return boss

func _run() -> void:
	var campus := Campus.new()
	root.add_child(campus)
	routes = Routes.new(campus, Rect2(-24, -16, 48, 55))
	for wave in [4, 5, 6]:
		await _direct(wave)
		_evade(wave)
		_cover(wave)
		_pursuit(wave)
	print("CHECK_SENTINELS: failed=", failures)
	quit(int(failures != 0))

func _direct(wave: int) -> void:
	var boss := _spawn(wave)
	for tick in 25:
		boss.advance(STEP, PLAYER)
	_expect(harm == 0 and cues.is_empty(), boss.title + ": czas na unik przed atakiem")
	var actor: AnimationPlayer = boss.find_children("*", "AnimationPlayer", true, false)[0]
	var frame := actor.current_animation_position
	var point := boss.target()
	boss.flash()
	await physics_frame
	await physics_frame
	_expect(actor.current_animation_position == frame and boss.target() == point, boss.title + ": pauza zatrzymuje pozę i cel")
	boss.advance(STEP, PLAYER)
	_expect(is_equal_approx(actor.current_animation_position, frame + STEP) and boss.target() != point, boss.title + ": powrót z pauzy")
	for tick in 47:
		boss.advance(STEP, PLAYER)
	_expect(harm > 0 and cues == [["stomp"], ["toll"], ["snare"]][wave - 4], boss.title + ": bezruch pod ostrzałem")
	if wave == 4:
		var crash := boss.position
		for tick in 23:
			boss.advance(STEP, PLAYER)
		_expect(crash.z > PLAYER.z and crash.z < 39 and boss.position == crash, "Taran: oszołomienie przy murze")
		for tick in 32:
			boss.advance(STEP, PLAYER)
		_expect(boss.position.z < crash.z - 1.0, "Taran: powrót do pościgu po uderzeniu")
	print("CHECK_SENTINELS: %s damage=%d target=%s" % [boss.title, harm, point])
	boss.free()

func _evade(wave: int) -> void:
	var boss := _spawn(wave)
	var player := PLAYER
	for tick in 112:
		if wave == 5:
			var jump := maxf(0, tick - 48) * STEP
			player.y = maxf(0, 7.1 * jump - 12.0 * jump * jump)
		elif tick >= 25:
			player.x = minf(3.0, player.x + 6.4 * STEP)
		boss.advance(STEP, player)
	_expect(not cues.is_empty() and harm == 0, boss.title + ": unik w bok lub skok nad falą")
	boss.free()

func _cover(wave: int) -> void:
	var boss := _spawn(wave, Vector3(3.75, 0, 17))
	var player := Vector3(3.75, 0, 9.5)
	for tick in 82:
		if tick == 24:
			player = Vector3(7.75, 0, 5.5)
		boss.advance(STEP, player)
	_expect(not cues.is_empty() and harm == 0, boss.title + ": ściana zatrzymuje rozpoczęty atak")
	boss.free()

func _pursuit(wave: int) -> void:
	var boss := _spawn(wave, Vector3(18, 0, 31))
	var player := Vector3(7, 0, -10)
	var ticks := 0
	while harm == 0 and ticks < 450:
		var previous := boss.position
		boss.advance(STEP, player)
		if not routes.clear(previous + Vector3.UP, boss.position + Vector3.UP):
			_expect(false, boss.title + ": przejście przez ścianę")
			break
		ticks += 1
	_expect(harm > 0 and boss.position.z < 6, boss.title + ": pościg z placu przez wejście, pozycja %s" % boss.position)
	print("CHECK_SENTINELS: %s pursuit=%.2fs" % [boss.title, ticks * STEP])
	boss.free()
