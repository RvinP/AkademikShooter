extends SceneTree

const Worm = preload("res://roof_worm.gd")
const DT := 1.0 / 30.0
const ROOF := Vector3(0, 24, 14)

var worm := Worm.new()
var cues: Array[String] = []
var hits: Array[int] = []
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _length() -> float:
	var spine := worm._form.spine
	var length := 0.0
	for i in range(1, spine.size()):
		length += spine[i].distance_to(spine[i - 1])
	return length

func _run() -> void:
	worm.position = ROOF
	root.add_child(worm)
	worm.attack.connect(func(cue: String): cues.append(cue))
	worm.damage.connect(func(amount: int): hits.append(amount))
	var start := worm.target() - ROOF
	_expect(start.is_finite() and start.y > 0 and start.z < -17, "Paszcza nad północną krawędzią dachu")
	var stationary := Vector3(0, 0, 11)
	var player := stationary
	var peak := 0.0
	var melee_frames := 0
	var warned := -1
	var max_error := 0.0
	for frame in 420:
		worm.advance(DT, player)
		var center := worm.target() - ROOF
		max_error = maxf(max_error, absf(_length() - 100.0))
		peak = maxf(peak, center.y)
		if cues.size() == 1 and warned < 0:
			warned = frame
		if cues.size() < 3 and not hits.is_empty():
			_expect(false, "Brak obrażeń przed uderzeniem")
			break
		if cues.size() == 3 and center.distance_to(stationary + Vector3.UP * 1.62) < 2.2:
			if melee_frames == 0:
				_expect(warned >= 0 and frame - warned > 30, "Czas na unik od ryku do uderzenia")
				worm.flash()
			melee_frames += 1
		if cues.size() >= 4:
			player.x = minf(player.x + DT * 6.4, 3.0)
		if cues.size() == 6:
			_expect(absf(center.x) < 0.6, "Paszcza trafia w ślad, nie śledzi uniku")
			break
	_expect(max_error < 0.001, "Sto metrów kręgosłupa w każdej pozie")
	_expect(peak > 15.0, "Uniesienie paszczy wysoko nad dach")
	_expect(melee_frames >= 60, "Przynajmniej dwie sekundy na kontrę wręcz")
	_expect(cues == ["roar", "snare", "stomp", "roar", "snare", "stomp"], "Zapowiedź i uderzenie obu ataków")
	_expect(hits.size() == 1 and hits[0] > 0, "Jedno trafienie bez ruchu, unik drugiego ataku")
	for corner in [Vector3(-17, 0, -17), Vector3(17, 0, 17)]:
		var count := hits.size()
		for frame in 200:
			worm.advance(DT, corner)
			if hits.size() > count:
				break
		var eye: Vector3 = ROOF + corner + Vector3.UP * 1.62
		_expect(hits.size() == count + 1 and worm.target().distance_to(eye) < 2.2, "Paszcza dosięga narożnika")
		_expect(absf(_length() - 100.0) < 0.001, "Pełna długość w narożniku")
	worm.free()
	if failures == 0:
		print("OK: 100 m, zamach, cios, unik i kontra na dachu")
	quit(failures)
