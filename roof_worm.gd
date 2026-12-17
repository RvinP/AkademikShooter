extends Node3D

signal damage(amount: int)
signal attack(cue: String)

const Form = preload("res://roof_worm_form.gd")
const REAR := 1.12
const IMPACT := REAR + 0.63
const RISE := IMPACT + 2.7
const CYCLE := RISE + 1.86
const REACH := 2.85
const WATCH := "Celuj w gardziel. Czekaj na ryk"

var title := "Cmentarna Dżdżownica • Dach"
var hint := WATCH
var radius := 1.62
var _form := Form.new()
var _time := 0.0
var _phase := -2.35
var _mark := Vector3.ZERO
var _bite := Vector3.BACK
var _gaze := Vector3.BACK
var _flash := 0.0

func _ready() -> void:
	add_child(_form)
	_form.setup(REACH)
	_pose()

func target() -> Vector3:
	return _form.head.global_position

func flash() -> void:
	_flash = 0.1
	_form.skin.set_shader_parameter("flash", 1.0)

func advance(delta: float, player: Vector3) -> void:
	_time += delta
	_phase += delta
	if _phase >= CYCLE:
		_phase -= CYCLE
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta)
		_form.skin.set_shader_parameter("flash", _flash * 10.0)
	var foot := Vector3(player.x, 0, player.z)
	if _phase < 0.0 or _phase >= RISE:
		_gaze = _gaze.lerp(foot, 1.0 - exp(-delta * 4.0))
	var before := _phase - delta
	if before < 0.0 and _phase >= 0.0:
		_mark = foot
		_bite = Vector3(3, 0, -23).direction_to(_mark)
		hint = "W bok! Zejdź z krwawego śladu"
		attack.emit("roar")
	if before < REAR and _phase >= REAR:
		attack.emit("snare")
	if before < IMPACT and _phase >= IMPACT:
		hint = "Teraz! Uderz w odsłoniętą gardziel"
		attack.emit("stomp")
		if foot.distance_squared_to(_mark) <= REACH * REACH:
			damage.emit(24)
	if before < RISE and _phase >= RISE:
		hint = WATCH
	_pose()

func _pose() -> void:
	var emerge := smoothstep(0.0, 1.92, _time)
	var lift := smoothstep(RISE, CYCLE, _phase)
	var rush := clampf((_phase - REAR) / (IMPACT - REAR), 0.0, 1.0)
	var down := rush * rush - lift
	var charge := smoothstep(0.0, REAR, _phase) - smoothstep(IMPACT, IMPACT + 0.22, _phase)
	var raised := Vector3(3.0 + 2.9 * sin(_time * 1.06), 9.0 + 0.65 * sin(_time * 2.05), -16.8)
	raised += Vector3(-2.2, 7.6, -1.6) * charge
	raised = Vector3(-2, 2.8, -20.5).lerp(raised, emerge)
	var rest := maxf(_phase - IMPACT, 0.0)
	var low := _mark - _bite * 1.85
	low.y = 1.74 - 0.63 * exp(-rest * 7.0) * cos(rest * 15.0) + 0.13 * sin(rest * 4.0)
	var center := raised.lerp(low, down)
	center.y += 3.2 * sin(PI * rush) + 3.8 * sin(PI * lift)
	var focus := _gaze.lerp(_mark, charge)
	var aim := focus + Vector3.UP * 1.62 - raised
	aim.z = maxf(2.5, aim.z)
	var facing := aim.normalized().lerp(_bite, down).normalized()
	var gape := 0.26 + 0.65 * charge - 0.82 * smoothstep(0.77, 1.0, rush)
	gape += 0.82 * smoothstep(0.0, 0.39, rest) + 0.56 * (1.0 - lift) * smoothstep(0.05, 0.57, rest)
	_form.pose(_time, center, facing, clampf(gape, 0.0, 1.0), charge, down)
	_form.stain(_mark, _phase / IMPACT)
