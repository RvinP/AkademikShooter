extends "res://horde_replay.gd"

const Beast = preload("res://trench_beast.gd")
const Bell = preload("res://bell.gd")
const Corona = preload("res://corona.gd")
const STEP := 1.0 / 60.0
const MINIMUM := Vector3(-32, -12, -8)
const MAXIMUM := Vector3(32, 19, 40)
var _damage := 0
var _warnings := 0

func _run() -> void:
	var bell := Bell.new()
	_start(bell)
	for x: int in [0, -32, 32]:
		var eye := Vector3(x, 10, 24)
		_suction(bell, eye, 0)
		_suction(bell, eye, 0)
		_suction(bell, eye, -1 if x >= 0 else 1)
		_suction(bell, eye, -1)
	_suction(bell, Beast.START, 1)
	_suction(bell, MINIMUM, 1)
	_suction(bell, MAXIMUM, -1)
	_suction(bell, MAXIMUM, -1, true)
	_attack(bell)
	_expect(bell.pull == Vector3.ZERO, "Po pokonaniu Dzwonu wir nie ściąga gracza")
	bell.free()
	var crown := Corona.new()
	_start(crown)
	for eye: Vector3 in [Beast.START, MINIMUM, MAXIMUM]:
		_slit(crown, eye)
		_return_wave(crown, eye)
	_attack(crown)
	crown.free()
	print("CHECK_TRENCH: failed=", failures)
	quit(int(failures != 0))

func _start(stage: Beast) -> void:
	root.add_child(stage)
	stage.struck.connect(func(amount: int): _damage += amount)
	stage.warning.connect(func():
		_warnings += 1
		_expect(stage.danger > 0.0, "Widać zagrożenie w chwili ostrzeżenia"))

func _warn(stage: Beast, eye: Vector3) -> void:
	var warnings := _warnings
	var damage := _damage
	for tick in 330:
		stage.advance(STEP, eye)
		if stage.danger > 0.0:
			break
	_expect(_warnings == warnings + 1 and _damage == damage, "Atak zapowiedziany bez obrażeń")
	_expect(not stage.shoot(eye, eye.direction_to(stage.aim)), "Serce osłonięte podczas ataku")

func _suction(bell: Bell, eye: Vector3, side: int, wrong_axis := false) -> void:
	var returning := _warnings % 2 == 1
	_warn(bell, eye)
	_expect(bell.vertical == returning and bell.locked_at == eye, "Po wirze prąd zamyka drogę w bok w nowym miejscu")
	var start := eye
	var damage := _damage
	var direction := Vector3.UP if returning and not wrong_axis else Vector3.RIGHT
	for tick in 150:
		var speed := direction * side * 9.0 if tick >= 30 else Vector3.ZERO
		eye = (eye + STEP * (bell.pull + speed)).clamp(MINIMUM, MAXIMUM)
		bell.advance(STEP, eye)
		if bell.danger == 0.0:
			break
		if tick == 60 and side:
			_expect(bell.pull.dot(speed) < 0, "Wir przeciwdziała ruchowi pływaka")
	_expect(eye.z < start.z or start.z == MINIMUM.z, "Wir przyciąga do paszczy")
	_expect(bell.danger == 0.0 and bell.pull == Vector3.ZERO, "Koniec ssania po ciosie")
	_expect((_damage > damage) == (side == 0 or wrong_axis), "Ucieczka z wiru: x=%s, kierunek=%s" % [start.x, side])

func _slit(crown: Corona, eye: Vector3) -> void:
	for offset: float in [0.0, 3.25, -3.25, 3.26, -3.26]:
		_warn(crown, eye)
		var gap := crown.gap_x
		var damage := _damage
		var swimmer := eye
		var target := gap + offset
		_expect(absf(gap) + Corona.GAP_RADIUS <= 32.0 and absf(eye.x - gap) > Corona.GAP_RADIUS, "Szczelina w obrębie areny wymaga ruchu")
		for tick in 150:
			if tick >= 5:
				swimmer.x = move_toward(swimmer.x, target, 9.0 * STEP)
			crown.advance(STEP, swimmer)
			if crown.danger == 0.0:
				break
		_expect(crown.danger == 0.0 and crown.gap_x == gap and is_equal_approx(swimmer.x, target), "Zwykły ruch wystarcza do osiągnięcia szczeliny")
		_expect((_damage == damage) == (absf(offset) <= 3.25), "Krawędź szczeliny: %s m" % offset)
	_warn(crown, eye)
	var before := _damage
	for tick in 130:
		crown.advance(STEP, eye)
	_expect(_damage > before, "Bez ruchu fala dosięga gracza nawet przy ścianie")

func _return_wave(crown: Corona, eye: Vector3) -> void:
	var damage := _damage
	var gap := eye.x
	for wave in 2:
		_warn(crown, eye)
		if wave == 1:
			_expect(absf(gap - crown.gap_x) > 2.0 * Corona.GAP_RADIUS, "Druga fala zalewa poprzednią szczelinę")
		gap = crown.gap_x
		for tick in 120:
			if tick >= 20:
				eye.x = move_toward(eye.x, gap, 9.0 * STEP)
			crown.advance(STEP, eye)
			if crown.danger == 0:
				break
		_expect(is_equal_approx(eye.x, gap) and _damage == damage, "Obie luki są dostępne po odczytaniu sygnału")

func _attack(stage: Beast) -> void:
	var eye := Beast.START
	var cooldown := 0
	var elapsed := 0.0
	for tick in 2400:
		stage.advance(STEP, eye)
		elapsed += STEP
		cooldown -= 1
		if not stage.vulnerable or cooldown > 0:
			continue
		var ray := eye.direction_to(stage.aim)
		var right := ray.cross(Vector3.UP).normalized()
		var miss := eye.direction_to(stage.aim + right * 7.0)
		var hit := eye.direction_to(stage.aim + right * 3.0)
		var health := stage.health
		_expect(not stage.shoot(eye, -ray) and not stage.shoot(eye, miss), "Strzał za siebie i w pancerz")
		_expect(stage.shoot(eye, hit) and stage.health == health - 1, "Trafienie w odsłonięte serce z %s" % eye)
		_expect(not stage.shoot(eye, ray), "Jeden grot nie rani dwa razy")
		if stage.health == 0:
			break
		cooldown = 54
		eye = MINIMUM if stage.health % 2 else MAXIMUM
	_expect(stage.health == 0, "Harpun wystarcza do pokonania bestii")
	var damage := _damage
	var warnings := _warnings
	for tick in 330:
		stage.advance(STEP, eye)
	_expect(not stage.shoot(eye, eye.direction_to(stage.aim)) and not stage.vulnerable, "Nie można trafić martwej bestii")
	_expect(stage.danger == 0.0 and _damage == damage and _warnings == warnings, "Martwa bestia nie atakuje")
	print("Harpoon: ", stage.get_script().resource_path, " ", snappedf(elapsed, 0.01), " s")
