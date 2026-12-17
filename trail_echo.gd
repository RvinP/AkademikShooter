extends Node3D

const Trail = preload("res://pilgrimage.gd")
const Elders = preload("res://forest_elders.gd")
const Gods = preload("res://old_gods.gd")
const Camps = preload("res://clan_encounter.gd")
const GIANTS = Elders.POSITIONS + Gods.POSITIONS
const NAMES := ["Strażnik", "Ślepiec", "Głodny", "Dzwonnik", "Ćma", "Pątnik", "Nosiciel", "Wdowa", "Paszcza"]
enum { NONE, CAMP, LAKE, MOUTH, GIANT }
var camps := Camps.new()
var gods := Gods.new()
var flock := preload("res://startled_flock.gd").new()
var sky := preload("res://sky_devourer.gd").new(17.0)
var stone := preload("res://warning_stone.gd").new()
var label := ""
var focus := Vector3.ZERO
var kind := NONE
var index := -1
var _answer := ""
var _age := 10.0
var _called := NONE
var _which := -1

func _ready() -> void:
	for child in [camps,gods,flock,sky,stone]:
		add_child(child)

func _choose(eye: Vector3, forward: Vector3, underground: bool, slain: int) -> void:
	kind = NONE
	index = -1
	label = ""
	if _age < 3.8:
		if _age < 2.45:
			label = _answer
		return
	if camps.site >= 0 and eye.distance_squared_to(camps.position) < 32*32:
		if camps.called < 0 and (camps.site != 0 or camps.time < 6.4):
			kind = CAMP
			index = camps.site
			focus = camps.position + Vector3(-11,1.8,0)
			label = Camps.ACTIONS[index]
		return
	if eye.distance_squared_to(Trail.Mouth.EXIT) < 67*67:
		kind = MOUTH
		label = "Zagwiżdż w głąb jaskini"
		focus = Trail.Mouth.EXIT+Vector3.UP*2.7
		return
	for i in Trail.LAKES.size():
		var lake: Vector3 = Trail.LAKES[i]
		if eye.distance_squared_to(lake) < 82*82:
			kind = LAKE
			index = i
			label = "Spłosz stado" if i == 0 else "Odpowiedz chórowi"
			focus = lake+Vector3.UP if i == 0 else Vector3(-24,3.7,-1416)
			return
	if underground:
		return
	var best := INF
	for i in GIANTS.size():
		if slain & (1 << i):
			continue
		var at: Vector3 = GIANTS[i]
		var gap := eye.distance_squared_to(at)
		if gap > 88*88:
			continue
		var score := gap-3200*forward.dot(eye.direction_to(at))
		if score < best:
			best = score
			index = i
	if index >= 0:
		kind = GIANT
		focus = GIANTS[index]+Vector3.UP*(22 if index < 6 else 17)
		label = "Przywołaj uwagę   /   "+NAMES[index]

func silence(giant: int) -> void:
	if kind == GIANT and index == giant:
		kind = NONE
		index = -1
		label = ""
	if _called == GIANT and _which == giant:
		_age = 10.0
		_called = NONE
		label = ""

func respond(game) -> void:
	if kind == NONE or game.outside < 0 or game.state != "play":
		return
	if kind == GIANT and (game.underground or game.threats.slain & (1 << index)):
		return
	_age = 0
	_called = kind
	_which = index
	var cue := "elder"
	match kind:
		CAMP:
			camps.intervene()
			_answer = Camps.ANSWERS[index]
			cue = "call"
		GIANT:
			_answer = NAMES[index]+" odpowiada"
		LAKE, MOUTH:
			if kind == MOUTH or index == 0:
				if game.threats.attacker != game.threats.FLOCK:
					flock.flush(focus,game.camera.global_position)
				cue = "bough"
				_answer = "Z głębi zrywa się rój" if kind == MOUTH else "Stado wzbija się nad wodę"
			else:
				_answer = "Chór schodzi z brzegu"
				cue = "roar"
	game.sound.echo(cue,focus)
	kind = NONE
	label = _answer

func advance(delta: float, game) -> void:
	var eye: Vector3 = game.camera.global_position
	_age += delta
	var reaction := smoothstep(0,0.68,_age)*(1.0-smoothstep(1.86,3.8,_age))
	var threats = game.threats
	if not game.underground:
		var giant := _which if _called == GIANT else -1
		var count := Elders.POSITIONS.size()
		game.elders.pose(game.elapsed,eye,giant,reaction,threats.slain,threats.attacker,threats.wind)
		gods.pose(game.elapsed,eye,giant-count,reaction,threats.slain >> count,threats.attacker-count,threats.wind)
	if game.outside < 0:
		return
	camps.advance(delta,eye,game.sound)
	flock.advance(delta)
	_choose(eye,-game.camera.global_basis.z,game.underground,threats.slain)
	game.choir.pose(game.outside,eye,reaction if _called == LAKE and _which == 1 else 0.0)
	if game.outside >= game.SILENCE:
		if not game.underground:
			sky.advance(delta,game.camera,game.sound)
		stone.advance(delta,game.player,game.watchers,game.sound)
