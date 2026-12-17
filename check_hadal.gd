extends "res://horde_replay.gd"

const Hadal = preload("res://hadal.gd")
const STEP := 0.05
var _stage: Hadal
var _damage := 0
var _warnings := 0

func _start() -> void:
	_stage = Hadal.new()
	root.add_child(_stage)
	_stage.struck.connect(func(amount: int): _damage += amount)
	_stage.warning.connect(func():
		_warnings += 1
		_expect(_stage.danger > 0.0, "Sygnał razem z błyskiem oka"))

func _run() -> void:
	_start()
	_defense()
	_stage.free()
	_start()
	_attack()
	_stage.free()
	_abyss_dodge(false)
	_abyss_dodge(true)
	print("CHECK_HADAL: failed=", failures)
	quit(int(failures != 0))

func _abyss_dodge(smite: bool) -> void:
	var ocean := preload("res://ocean.gd").new()
	ocean.encounter = ocean.ABYSS
	root.add_child(ocean)
	var eye := ocean.camera.global_position
	var boss = ocean.stage
	_expect(boss.shoot(eye,eye.direction_to(boss.aim),smite), "Trafienie w oko rozpoczyna walkę na dnie")
	for direction in [-1,1]:
		for tick in 200:
			ocean._physics_process(STEP)
			if boss.danger > 0:
				break
		_expect(boss.danger > 0 and boss.phase == (3 if smite else 1), "Ostrzeżenie przed ciosem na dnie")
		ocean.player.position += boss.dodge * direction * ocean.DODGE
		var safe: bool = ocean.hud._hint().begins_with("Poza zasięgiem")
		var before := ocean.life
		for tick in 40:
			ocean._physics_process(STEP)
			if boss.danger == 0:
				break
		_expect(boss.danger == 0 and (ocean.life == before) == (not smite or direction == 1), "Tylko TO trafia po uniku w przeciwną stronę")
		_expect(safe == (ocean.life == before), "Wskazówka o bezpieczeństwie musi odpowiadać wynikowi ciosu: faza %d, kierunek %d" % [boss.phase,direction])
	ocean.free()

func _defense() -> void:
	var eye := Vector3(32, 19, 40)
	for dodge: Vector3 in [Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD, Vector3.LEFT, Vector3.DOWN, Vector3.UP, Vector3.RIGHT, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]:
		var warnings := _warnings
		var before := _damage
		var vertical := warnings % 2 == 1
		for tick in 100:
			_stage.advance(STEP, eye)
			if _stage.danger > 0:
				break
			if vertical:
				_expect(not _stage.vulnerable, "Oko nie otwiera się pomiędzy ciosami")
		_expect(_warnings == warnings + 1 and _damage == before, "Najpierw ostrzeżenie, bez obrażeń")
		_expect(_stage.vertical == vertical, "Po ukąszeniu nadchodzi szeroki atak")
		for tick in 30:
			if tick >= 6:
				eye += dodge * 9.0 * STEP
			_stage.advance(STEP, eye)
			if tick == 7:
				_expect(not _stage.shoot(eye, eye.direction_to(_stage.aim)) and not _stage.vulnerable, "Nie można strzelić przez wysuwającą się paszczę")
			if tick == 17:
				_expect(_stage.danger > 0.7 and _damage == before, "Przed uderzeniem jest czas na unik")
				_expect(not _stage.vulnerable and not _stage.shoot(eye, eye.direction_to(_stage.aim)), "Zamknięte oko odpiera harpun")
			if _stage.danger == 0.0:
				break
		for tick in 5:
			_stage.advance(STEP, eye)
		_expect(not _stage.shoot(eye, eye.direction_to(_stage.aim)) and not _stage.vulnerable, "Ćwierć sekundy po ciosie paszcza nadal zasłania oko")
		for tick in 5:
			_stage.advance(STEP, eye)
		_expect(not _stage.vulnerable, "Oko pozostaje zamknięte do wycofania paszczy")
		if dodge == Vector3.ZERO or (vertical and dodge.y == 0.0):
			_expect(_damage - before in range(25, 35), "Cios trafia przy bezruchu lub złej osi powtórnego uniku")
		else:
			_expect(_damage == before, "Unik po namierzeniu: %s" % dodge)
	_expect(_damage >= 100 and _stage.health == _stage.maximum, "Bierność zabija gracza, nie potwora")

func _attack() -> void:
	var eye := Hadal.START
	var forward := eye.direction_to(_stage.aim)
	_expect(not _stage.shoot(eye, -forward), "Strzał w przeciwnym kierunku")
	_expect(_stage.shoot(eye, forward), "Otwarta źrenica z miejsca zanurzenia")
	_expect(not _stage.vulnerable and not _stage.shoot(eye, forward), "Mrugnięcie wyklucza drugie trafienie")
	for tick in 40:
		_stage.advance(STEP, eye)
		if _stage.vulnerable:
			break
	var high := _stage.aim + Vector3.UP * 5
	_expect(_stage.vulnerable and not _stage.shoot(eye, eye.direction_to(high)), "Powoli otwierająca się powieka osłania górę źrenicy")
	for i in range(1, _stage.maximum):
		eye = Vector3(32 if i % 2 else -32, 19 if i % 4 < 2 else -12, -8 if i % 3 else 40)
		var open_ticks := 0
		for tick in 120:
			_stage.advance(STEP, eye)
			open_ticks = open_ticks + 1 if _stage.vulnerable and _stage.danger == 0 else 0
			if open_ticks == 10:
				break
		var right := eye.direction_to(_stage.aim).cross(Vector3.UP).normalized()
		var iris := _stage.aim + right * 6.3
		_expect(not _stage.shoot(eye, eye.direction_to(iris)), "Tęczówka nie jest źrenicą")
		var pupil := _stage.aim + right * 3.8
		_expect(_stage.shoot(eye, eye.direction_to(pupil)) and _stage.health == _stage.maximum - i - 1, "Trafienie z krańca areny: %s" % eye)
	var damage := _damage
	var warnings := _warnings
	for tick in 100:
		_stage.advance(STEP, eye)
	_expect(_stage.health == 0 and not _stage.shoot(eye, eye.direction_to(_stage.aim)), "Po zwycięstwie nie można ponownie zranić oka")
	_expect(_stage.danger == 0 and _damage == damage and _warnings == warnings, "Tonąca bestia nie atakuje")
