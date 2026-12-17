extends Node3D

signal damage(amount: int)
signal stomp

const Routes = preload("res://swarm_routes.gd")
const Model = preload("res://colossus_model.gd")
const M = preload("res://masonry.gd")
const BOOTS := Vector3(0, 0, 29)
const STOMP_RADIUS := 8.0
const BLAST_RADIUS := 3.6
const FLIGHT := 0.62
const LANE := 2.8
const CROSSING := 27.6

class Giant:
	var model := Model.new()
	var wait: float
	var windup := 0.0
	var kick: bool
	var aim: Vector3
	var origin: Vector3

var boots := false
var grace := 8.0
var radius := 1.55
var hp: Array[int] = [12, 12]
var _routes: Routes
var _giants: Array[Giant] = []
var _cores: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _pickup := Node3D.new()
var _pair := Node3D.new()
var _time := 0.0

func setup(routes: Routes) -> void:
	_routes = routes
	var m := M.new()
	_beacon(m)
	for i in 2:
		var giant := Giant.new()
		_giants.append(giant)
		giant.wait = 0.4 + i * 1.25
		var model := giant.model
		model.position = Vector3(-10, 0, 28) if i == 0 else Vector3(10, 0, 33.5)
		model.rotation.y = atan2(-model.position.x, BOOTS.z - model.position.z)
		add_child(model)
		model.setup(i, m, radius)
		_cores[i] = model.core.global_position
	m.finish()
	m.free()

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

func advance(delta: float, player: Vector3) -> void:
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
	for i in 2:
		var giant := _giants[i]
		var model := giant.model
		if hp[i] == 0:
			if model.visible:
				model.pose(delta, false, 0, false)
			continue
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
		model.pose(delta, model.position != start, charge, giant.kick and giant.windup > 0)
		_cores[i] = model.core.global_position

func _pursue(i: int, player: Vector3, delta: float) -> void:
	var model := _giants[i].model
	var foot := model.position
	var gap := Vector3(player.x, 0, player.z) - foot
	var goal := Vector3(player.x, 0, player.z) - gap.normalized() * 5.0
	if player.z >= 8 and absf(player.x) > 5.55:
		goal.z = maxf(CROSSING, goal.z)
	var other := _giants[1 - i].model.position
	if hp[1 - i] > 0 and goal.distance_squared_to(other) < 36:
		goal.x += -5.0 if i == 0 else 5.0
	var to_lane := goal.z < CROSSING and absf(foot.x) > LANE
	var from_lane := foot.z < CROSSING and absf(goal.x) > LANE and goal.z >= CROSSING
	if to_lane or from_lane:
		goal = Vector3(clampf(goal.x, -LANE, LANE), 0, CROSSING)
	var next := foot.move_toward(_plaza(goal), (3.3 + i * 0.55) * delta)
	if hp[1 - i] == 0 or next.distance_squared_to(other) >= 29:
		model.position = next

func _plaza(goal: Vector3) -> Vector3:
	var width := LANE if goal.z < CROSSING else 11.6
	return Vector3(clampf(goal.x, -width, width), 0, clampf(goal.z, 11.6, 36.0))

func _prepare(giant: Giant, player: Vector3) -> void:
	var model := giant.model
	var torso := player + Vector3.UP * 0.9
	if not _routes.clear(model.core.global_position, torso):
		return
	var foot := model.position + Vector3.UP * 0.32
	giant.kick = player.y < 1.6 and foot.distance_squared_to(player) < STOMP_RADIUS * STOMP_RADIUS and _routes.clear(foot, torso)
	giant.aim = foot if giant.kick else torso
	giant.origin = model.core.global_position + Vector3.UP * 1.85
	if not giant.kick and not _routes.clear(giant.origin, giant.aim):
		return
	giant.windup = 1.0
	model.warning.position = giant.aim - Vector3.UP * (0.25 if giant.kick else 0.85)
	model.warning.scale = Vector3.ONE * (STOMP_RADIUS if giant.kick else BLAST_RADIUS)
	model.warning.show()
	model.rock.visible = not giant.kick

func _strike(giant: Giant, delta: float, player: Vector3) -> void:
	var model := giant.model
	giant.windup -= delta / (1.0 if giant.kick else 1.38)
	if not giant.kick:
		var flight := clampf(1.0 - giant.windup / FLIGHT, 0, 1)
		model.rock.position = giant.origin.lerp(giant.aim, flight)
		model.rock.scale = Vector3.ONE * minf(1.0, (1.0 - giant.windup) * 3.2)
	if giant.windup > 0:
		return
	model.rock.hide()
	model.warning.hide()
	giant.wait = 1.55 if giant.kick else 1.23
	stomp.emit()
	var torso := player + Vector3.UP * 0.9
	if giant.kick:
		if player.y > 1.6 or giant.aim.distance_squared_to(player) > STOMP_RADIUS * STOMP_RADIUS:
			return
	elif giant.aim.distance_squared_to(torso) > BLAST_RADIUS * BLAST_RADIUS:
		return
	if _routes.clear(giant.aim, torso) and _routes.clear(model.core.global_position, torso):
		damage.emit(34 if giant.kick else 24)
