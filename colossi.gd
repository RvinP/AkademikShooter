extends Node3D

signal damage(amount: int)
signal stomp

const Routes = preload("res://swarm_routes.gd")
const Boss = preload("res://colossus_model.gd")
const Titan = preload("res://titan_horde.gd")
const M = preload("res://masonry.gd")
const BOOTS := Vector3(0, 0, 29)
const COUNT := 24
const SPAWNS := [
	Vector3(-24, 0, 21), Vector3(-40, 0, -4), Vector3(-45, 0, -19), Vector3(-22, 0, 9),
	Vector3(-46, 0, -45), Vector3(-25, 0, -13), Vector3(-27, 0, -34), Vector3(-12, 0, 0),
	Vector3(-12, 0, -19), Vector3(-10, 0, -40), Vector3(-2, 0, 15), Vector3(3, 0, -29),
	Vector3(8, 0, -46), Vector3(8, 0, -10), Vector3(15, 0, -27), Vector3(11, 0, 7),
	Vector3(33, 0, -45), Vector3(27, 0, -18), Vector3(40, 0, -33), Vector3(29, 0, -6),
	Vector3(46, 0, -23), Vector3(24, 0, 14), Vector3(44, 0, -2), Vector3(40, 0, 9)
]
const BOSS_SCALE := 1.65
const BOSS_RADIUS := 3.0
const FLIGHT := 0.62

class Giant:
	var model: Node3D
	var speed: float
	var wait: float
	var reach: float
	var windup := 0.0
	var kick: bool
	var aim: Vector3
	var origin: Vector3

var boots := false
var grace := 8.0
var bosses := false
var remaining := COUNT
var defeated := 0
var radius := 1.9
var hp: Array[int] = []
var _routes: Routes
var _giants: Array[Giant] = []
var _reserves: Array[Giant] = []
var _fallen: Array[Node3D] = []
var _cores: Array[Vector3] = []
var _pickup := Node3D.new()
var _pair := Node3D.new()
var _time := 0.0

func setup(routes: Routes) -> void:
	_routes = routes
	var m := M.new()
	_beacon(m)
	for i in COUNT:
		var giant := Giant.new()
		giant.model = Titan.new()
		giant.speed = 3.25 + 0.23 * (i * 3 % 7)
		giant.wait = 0.45 + (i * 11 % COUNT) * 0.43
		add_child(giant.model)
		giant.model.setup(i, m)
		_giants.append(giant)
		_place(giant, SPAWNS[i], Vector3(0, 0, 45), 6)
	for i in 2:
		var giant := Giant.new()
		giant.model = Boss.new()
		giant.speed = 5.2 + i * 0.7
		giant.wait = 0.55 + i * 1.45
		add_child(giant.model)
		giant.model.hide()
		giant.model.scale = Vector3.ONE * BOSS_SCALE
		giant.model.setup(i, m, BOSS_RADIUS / BOSS_SCALE)
		_reserves.append(giant)
	m.finish()
	m.free()

func _place(giant: Giant, foot: Vector3, player: Vector3, health: int) -> void:
	var model := giant.model
	model.position = foot
	model.rotation.y = atan2(player.x - foot.x, player.z - foot.z)
	model.show()
	hp.append(health)
	_cores.append(model.core.global_position)

func _summon(player: Vector3) -> void:
	bosses = true
	_giants = _reserves
	remaining = _giants.size()
	radius = BOSS_RADIUS
	hp = []
	_cores = []
	for i in remaining:
		var foot := Vector3(-17 if i == 0 else 17, 0, -28 if player.z >= 0 else 28)
		_place(_giants[i], foot, player, 42)

func _beacon(m: M) -> void:
	var glow := 0x52efff
	add_child(_pickup)
	_pickup.position = BOOTS
	_pickup.add_child(_pair)
	m.at(_pickup)
	for i in 32:
		var radial := Vector3.BACK.rotated(Vector3.UP, TAU * i / 32)
		m.beam(radial + Vector3.UP * 0.06, radial.rotated(Vector3.UP, TAU / 32) + Vector3.UP * 0.06, 0.09, glow, M.GLOW)
	for i in 3:
		var arrow := Vector3.UP * (2.1 + i * 0.38)
		for s in [-1, 1]:
			m.beam(arrow, arrow + Vector3(s * 0.52, 0.25, 0), 0.12, glow, M.GLOW)
	m.put(Vector3.UP * 6.0, Vector3(0.095, 5.7, 0.095), glow, M.GLOW, M.DRUM)
	for s in [-1, 1]:
		m.at(_pair, Vector3(s * 0.26, 0, 0), s * 0.18)
		m.put(Vector3(0, 0.12, 0.14), Vector3(0.4, 0.28, 0.78), M.IRON, M.COPPER)
		m.put(Vector3(0, 0.0, 0.14), Vector3(0.42, 0.079, 0.8), glow, M.GLOW)
		m.put(Vector3.UP * 0.44, Vector3(0.41, 0.59, 0.44), M.PATINA, M.COPPER)
		for y in [0.27, 0.53, 0.74]:
			m.put(Vector3.UP * y, Vector3(0.45, 0.09, 0.48), M.GOLD, M.COPPER)
		m.put(Vector3(0, 0.25, -0.29), Vector3(0.28, 0.62, 0.28), M.IRON, M.COPPER, M.DRUM)
		m.put(Vector3(0, -0.18, -0.29), Vector3(0.23, 0.37, 0.23), glow, M.GLOW, M.SPIRE, Basis(Vector3.RIGHT, PI))
	var light := OmniLight3D.new()
	light.position.y = 1.45
	light.light_color = Color("67faff")
	light.light_energy = 3.2
	light.omni_range = 5.5
	_pickup.add_child(light)

func targets() -> Array[Vector3]:
	return _cores

func wound(index: int, amount: int) -> void:
	if hp[index] == 0:
		return
	hp[index] = maxi(0, hp[index] - amount)
	_giants[index].model.recoil(hp[index] == 0)
	if hp[index] == 0:
		_cores[index] = Vector3.INF
		_fallen.append(_giants[index].model)
		remaining -= 1
		defeated += 1

func advance(delta: float, player: Vector3) -> void:
	if not bosses and remaining == 0:
		_summon(player)
	for i in range(_fallen.size() - 1, -1, -1):
		var body := _fallen[i]
		body.pose(delta, false, 0.0, false)
		if not body.visible:
			_fallen.remove_at(i)
			body.queue_free()
	var active := maxf(0, delta - grace)
	_time += delta
	if not boots:
		grace = maxf(0, 8.0 - _time)
		_pair.position.y = 0.71 + 0.13 * sin(_time * 3)
		_pair.rotation.y = _time * 1.8
		if absf(player.y) < 0.06 and Vector3(player.x, 0, player.z).distance_squared_to(BOOTS) <= 1.35 * 1.35:
			boots = true
			grace = 0
			_pickup.hide()
	for i in _giants.size():
		if hp[i] == 0:
			continue
		var giant := _giants[i]
		var model := giant.model
		var gap := player - model.position
		gap.y = 0
		model.rotation.y = rotate_toward(model.rotation.y, atan2(gap.x, gap.z), 3.25 * delta)
		var start := model.position
		if active > 0:
			if giant.windup <= 0:
				_pursue(i, player, active)
				giant.wait -= active
				if giant.wait <= 0:
					_prepare(giant, player)
			if giant.windup > 0:
				_strike(giant, active, player)
		var charge := 1.0 - giant.windup if giant.windup > 0 else 0.0
		model.pose(delta, model.position.distance_squared_to(start) > delta * delta * 0.25, charge, giant.kick and giant.windup > 0)
		_cores[i] = model.core.global_position

func _pursue(i: int, player: Vector3, delta: float) -> void:
	var giant := _giants[i]
	var foot := giant.model.position
	var goal := Vector3(player.x, 0, player.z)
	goal += goal.direction_to(foot) * (10.0 if bosses else 5.5)
	var next := foot.move_toward(goal, giant.speed * delta)
	var spacing := 13.0 if bosses else 6.2
	for j in _giants.size():
		if j == i or hp[j] == 0:
			continue
		var other := _giants[j].model.position
		if next.distance_squared_to(other) < spacing * spacing:
			next = other + other.direction_to(next) * spacing
	var limit := 47.0 if bosses else 51.0
	giant.model.position = Vector3(clampf(next.x, -limit, limit), 0, clampf(next.z, -limit, limit))

func _prepare(giant: Giant, player: Vector3) -> void:
	var model := giant.model
	var torso := player + Vector3.UP * 0.9
	if not _routes.clear(model.core.global_position, torso):
		return
	var foot := model.position + Vector3.UP * 0.32
	giant.reach = 12.5 if bosses else 7.5
	giant.kick = player.y < 1.6 and foot.distance_squared_to(player) < giant.reach * giant.reach
	if not giant.kick:
		giant.reach = 4.3 if bosses else 3.0
	giant.aim = foot if giant.kick else torso
	giant.origin = model.core.global_position + Vector3.UP * (4.5 if bosses else 2.6)
	if not giant.kick and not _routes.clear(giant.origin, giant.aim):
		return
	giant.windup = 1.0
	model.warning.position = giant.aim - Vector3.UP * (0.25 if giant.kick else 0.85)
	model.warning.scale = Vector3.ONE * giant.reach
	model.warning.show()
	model.rock.visible = not giant.kick

func _strike(giant: Giant, delta: float, player: Vector3) -> void:
	var model := giant.model
	giant.windup -= delta / (1.0 if giant.kick else 1.38)
	if not giant.kick:
		var flight := clampf(1.0 - giant.windup / FLIGHT, 0, 1)
		model.rock.position = giant.origin.lerp(giant.aim, flight) + Vector3.UP * (12.0 * flight * (1.0 - flight))
		model.rock.scale = Vector3.ONE * minf(1.0, (1.0 - giant.windup) * 3.2) * (BOSS_SCALE if bosses else 1.0)
	if giant.windup > 0:
		return
	model.rock.hide()
	model.warning.hide()
	giant.wait = 1.55 if bosses else 8.9
	stomp.emit()
	var torso := player + Vector3.UP * 0.9
	if giant.kick and player.y > 1.6:
		return
	if giant.aim.distance_squared_to(player if giant.kick else torso) > giant.reach * giant.reach:
		return
	if _routes.clear(giant.aim, torso) and _routes.clear(model.core.global_position, torso):
		var amount := 13 if giant.kick else 9
		damage.emit(amount * 2 if bosses else amount)
