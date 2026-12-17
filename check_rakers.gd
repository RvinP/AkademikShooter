extends "res://horde_replay.gd"

const Raker = preload("res://raker.gd")
const STEP := 1.0 / 60.0
var _warnings := 0
var _hits := 0
var _damage := 0

func _run() -> void:
	_fight(preload("res://mantle.gd").new(), Vector3.DOWN, Vector3.RIGHT)
	_fight(preload("res://ribbon.gd").new(), Vector3.LEFT, Vector3.DOWN)
	print("CHECK_RAKERS: failed=", failures)
	quit(int(failures != 0))

func _fight(boss: Raker, dodge: Vector3, along: Vector3) -> void:
	root.add_child(boss)
	boss.struck.connect(func(amount: int):
		_hits += 1
		_damage += amount)
	boss.warning.connect(func():
		_warnings += 1
		_expect(boss.danger > 0.0, "Wskazówka razem z sygnałem"))
	var eye := Raker.START
	_expect(not boss.shoot(eye, eye.direction_to(boss.aim)), "Nie trafiam przez zamknięty pysk")
	eye = Vector3(-32 if along == Vector3.RIGHT else 32, 19, 40)
	var returning := false
	for motion: Vector3 in [dodge, along, -dodge, dodge, along, -along, Vector3.FORWARD]:
		var warnings := _warnings
		var hits := _hits
		var escape := along if returning else dodge
		for tick in 330:
			boss.advance(STEP, eye)
			if boss.danger > 0:
				break
			if returning:
				_expect(not boss.vulnerable, "Pysk nie otwiera się między cięciami")
		_expect(_warnings == warnings + 1 and _hits == hits, "Jedno ostrzeżenie przed ciosem")
		_expect(absf(escape[boss.axis]) == 1.0 and boss.locked_at == eye, "Drugie cięcie przecina pierwszy unik w nowym miejscu")
		for tick in 90:
			if tick >= 20 and tick < 61:
				eye += motion * STEP * 9.0
			boss.advance(STEP, eye)
			if tick == 53:
				_expect(boss.danger > 0 and _hits == hits, "Czas na odpłynięcie bez przyspieszenia")
				_expect(not boss.shoot(eye, eye.direction_to(boss.aim)), "Pancerz chroni podczas cięcia")
			if boss.danger == 0:
				break
		_expect(boss.danger == 0, "Cięcie ma koniec")
		if motion.dot(escape) != 0:
			_expect(_hits == hits, "Ucieczka prostopadle do cięcia")
		else:
			_expect(_hits == hits + 1, "Nie da się uciec wzdłuż ostrza ani w głąb wody")
		returning = not returning
	var harm := _damage
	for tick in 540:
		boss.advance(STEP, eye)
		if _damage - harm >= 100:
			break
	_expect(_damage - harm >= 100, "Trzy cięcia pokonują nieruchomego gracza")
	var reload := 0
	var count := 0
	for tick in 2400:
		if reload == 0 and boss.vulnerable:
			var ray := eye.direction_to(boss.aim)
			_expect(absf(asin(ray.y)) < 1.32, "Cel w zasięgu kamery")
			_expect(not boss.shoot(eye, -ray), "Nie trafiam za siebie")
			var miss := boss.aim + ray.cross(Vector3.UP).normalized() * 10
			_expect(not boss.shoot(eye, eye.direction_to(miss)), "Nie trafiam obok narządu")
			_expect(boss.shoot(eye, ray), "Harpun w odsłonięty cel z %s" % eye)
			count += 1
			_expect(boss.health == boss.maximum - count and not boss.shoot(eye, ray), "Jeden cios do cofnięcia pyska")
			if boss.health == 0:
				break
			eye = Vector3(32 if count % 2 else -32, 19 if count % 4 < 2 else -12, -8 if count % 3 else 40)
			reload = 54
		boss.advance(STEP, eye)
		reload = maxi(0, reload - 1)
	_expect(boss.health == 0, "Sam harpun wystarczy")
	var signals := _warnings + _hits
	for tick in 360:
		boss.advance(STEP, eye)
	_expect(not boss.vulnerable and not boss.shoot(eye, eye.direction_to(boss.aim)), "Pokonana bestia nie przyjmuje trafień")
	_expect(boss.danger == 0 and signals == _warnings + _hits, "Opadająca bestia nie zadaje ciosów")
	boss.free()
