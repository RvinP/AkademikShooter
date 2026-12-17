extends Node

const Samples = preload("res://sound_samples.gd")
const Swarm = preload("res://swarm.gd")
const Pilgrimage = preload("res://pilgrimage.gd")
const Elders = preload("res://forest_elders.gd")
const RATE = Samples.RATE
const COMMON := ["flash", "slide", "load", "step", "crack", "door", "key", "hurt", "win", "loss", "near"]
const SIEGE_DB := {
	"rifle": -4.0, "marksman": -2.0, "blade": -7.0, "heavy": -5.0, "impact": -9.0,
	"reload": -8.0, "empty": -8.0, "tile": -12.0, "gravel": -12.0,
	"roar": -4.0, "stomp": -3.0, "spit": -7.0, "toll": -6.0, "snare": -7.0,
	"wind": -18.0, "vent": -18.0
}

const JUDGEMENTS := ["fissure", "shockwave", "firefall"]
const PLAZA_DB := {
	"deluge": -1.5, "wind": -17.0, "step": -10.0, "dirge": -11.0,
	"salvo": -7.0, "chitin": -8.0, "brood": -3.0, "sting": -4.0, "hive": -4.0, "shatter": -3.0
}
const OCEAN_DB := {
	"wind": -14.0, "vent": -17.0, "lapping": -10.0, "abyss": -4.0, "dive": -4.0,
	"pulse": -6.0, "marksman": -7.0, "snare": -10.0, "impact": -7.0, "toll": -6.0, "slide": -12.0,
	"rifle": -7.0, "heavy": -5.0, "regulator": -13.0, "leak": -15.0
}
const VOICES := [
	["tentacles", "lash"], ["pupil", "blink"], ["mantle", "shear"],
	["ribbon", "spines"], ["bell", "suction"], ["crown", "pressure"]
]
const COLOSSUS := ["colossus", "rupture"]
const PREDATOR := ["devourer", "gnash"]

static var _bank: Dictionary[String, AudioStreamWAV] = {}
static var _pitch_state: int
var _players: Dictionary[String, AudioStreamPlayer] = {}
var _rng := RandomNumberGenerator.new()
var _audible := DisplayServer.get_name() != "headless"
var _bus := &""
var _siege := false

var _outside: bool
var _wind: float
var _music: AudioStreamPlayer
var _score_db: float
var _duck_left := 0.0
var _hymn: AudioStreamPlayer
var _pressure: AudioStreamPlayer
var _pursuit: AudioStreamPlayer
var _attack_left := 0.0
var _phase := -1
var _voice: AudioStreamPlayer3D
var _scuff: AudioStreamPlayer3D
var _pipe: AudioStreamPlayer3D
var _trail: AudioStreamPlayer3D
var _echo: AudioStreamPlayer3D
var _warning: AudioStreamPlayer3D
var _trail_in := 0.0
var _village_turn := 0
var _distant: AudioStreamPlayer
var _distant_in := 1.6
var _speaker
var _strides := PackedInt32Array()
var _scan_in := 0.0
var _groan_in := 0.47
var _scuff_in := 0.0
var _pipe_in := 3.8
var _breaths := 1
var _ambient_in := 2.6
var _depth := 0

func _ready() -> void:
	set_process(false)
	_rng.seed = 1987
	if _bank.is_empty():
		var samples := Samples.new(_rng)
		for cue in COMMON:
			_bank[cue] = samples.synthesize(cue)
		_pitch_state = _rng.state
	else:
		_rng.state = _pitch_state
	for cue in COMMON:
		_player(cue, 4)

func _player(cue: String, voices: int) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = _bank[cue]
	player.max_polyphony = voices
	add_child(player)
	_players[cue] = player

func _emitter(reach: float, level: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.bus = _bus if not _bus.is_empty() else &"Master"
	player.max_distance = reach
	player.unit_size = 3.8
	player.volume_db = level
	player.max_db = level
	player.attenuation_filter_cutoff_hz = 6800
	add_child(player)
	return player

func score(offset: float, track: AudioStream = preload("res://nocturne.ogg"), gain := -14.0) -> void:
	if not _audible:
		return
	_score_db = gain
	_music = _stem(track, gain)
	_music.play(offset)

func _stem(track: AudioStream, gain: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = track
	player.volume_db = gain
	player.bus = _bus if not _bus.is_empty() else &"Master"
	add_child(player)
	return player

func _duck(seconds: float) -> void:
	_music.volume_db = _score_db - 12.0
	_duck_left = seconds
	set_process(true)

func forest() -> void:
	if not _audible:
		return
	var samples := Samples.new(_rng)
	for cue in ["wind", "scuff", "call", "impact", "roar", "pipe", "bark", "lapping", "bough", "elder"]:
		if not _bank.has(cue):
			_bank[cue] = samples.synthesize(cue)
	for cue in ["blade", "rifle", "marksman"]:
		if not _bank.has(cue):
			_bank[cue] = samples.synthesize(cue)
		_player(cue, 4)
		_players[cue].volume_db = SIEGE_DB[cue]
	_player("wind",1)
	_players.wind.volume_db = -25
	_players.wind.play()
	_players.step.volume_db = -10
	score(0.0,preload("res://vigil.ogg"),-6.0)
	_voice = _emitter(38,-3)
	_scuff = _emitter(29,-6)
	_trail = _emitter(130, -12)
	_trail.unit_size = 45
	_echo = _emitter(185, -5)
	_echo.unit_size = 36
	_warning = _emitter(185, -5)
	_warning.unit_size = 36

func warn(cue: String, origin: Vector3) -> void:
	if _audible:
		_emit(_warning,cue,origin)

func echo(cue: String, origin: Vector3) -> void:
	if _audible:
		_emit(_echo,cue,origin)

func trail(delta: float, listener: Vector3, silenced: int = 0) -> void:
	if not _audible or _players.wind.stream_paused or _trail.playing:
		return
	_trail_in -= delta
	if _trail_in > 0:
		return
	for town: Vector3 in Pilgrimage.TOWNS:
		if listener.distance_squared_to(town) < 84 * 84:
			match _village_turn:
				0: _emit(_trail, "call", town + Vector3.UP * 2)
				1: _emit(_trail, "pipe", town + Vector3(-16, 2, 4))
				2: _emit(_trail, "bark", town + Vector3(19, 1, -14))
			_village_turn = (_village_turn + 1) % 3
			_trail_in = _rng.randf_range(1.7, 3.6)
			return
	for lake: Vector3 in Pilgrimage.LAKES:
		if listener.distance_squared_to(lake) < 92 * 92:
			_emit(_trail, "lapping", lake + Vector3(0, 0, _rng.randf_range(-12, 12)))
			_trail_in = _rng.randf_range(0.2, 1.1)
			return
	for i in range(3, Elders.POSITIONS.size()):
		if silenced & (1 << i):
			continue
		var foot: Vector3 = Elders.POSITIONS[i]
		if listener.distance_squared_to(foot) < 86 * 86:
			_emit(_trail, "elder", foot + Vector3.UP * 18)
			_trail_in = _rng.randf_range(3.6, 6.2)
			return
	if listener.z < Pilgrimage.TOWNS[0].z:
		var side := 1 if _rng.randi() % 2 else -1
		_emit(_trail, "bough", listener + Vector3(side * 26, 9, _rng.randf_range(-35, 18)))
		_trail_in = _rng.randf_range(3.2, 7.5)
	else:
		_trail_in = 0.25

func watcher(from: Vector3, voice: bool) -> void:
	if not _audible:
		return
	if voice:
		_emit(_voice,"call",from)
	else:
		_emit(_scuff,"scuff",from)

func highland() -> void:
	if not _audible:
		return
	var samples := Samples.new(_rng)
	for cue in ["wind", "belfry"]:
		if not _bank.has(cue):
			_bank[cue] = samples.synthesize(cue)
		_player(cue,1)
	_players.wind.volume_db = -20
	_players.wind.play()
	_distant = _players.belfry
	_distant.volume_db = -18
	score(0.0,preload("res://vigil.ogg"),-8.0)
	_music.pitch_scale = 0.69
	_players.win.pitch_scale = 0.6
	set_process(true)

func start_siege() -> void:
	if not _audible:
		return
	_siege = true
	if not _bank.has("ward"):
		var samples := Samples.new(_rng)
		for cue in SIEGE_DB:
			if not _bank.has(cue):
				_bank[cue] = samples.synthesize(cue)
		for cue in ["scuff", "pipe", "call", "bark", "grunt", "ward"]:
			if not _bank.has(cue):
				_bank[cue] = samples.synthesize(cue)
		_rng.state = _pitch_state
	for cue in SIEGE_DB:
		_player(cue, 4 if cue == "rifle" else 2)
	_player("ward", 1)
	_combat_mix(SIEGE_DB)
	_distant = _players.ward
	_distant.volume_db = -21
	_players.key.pitch_scale = 0.62
	_players.win.pitch_scale = 0.72

	_voice = _emitter(18, -6)
	_scuff = _emitter(10, -13)
	_pipe = _emitter(24, -10)
	_mix_air()
	_players.wind.play()
	_players.vent.play()
	score(0.0)
	set_process(true)

func _combat_mix(levels: Dictionary) -> void:
	_bus = StringName("Combat %d" % get_instance_id())
	var index := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index, _bus)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.5
	AudioServer.add_bus_effect(index, limiter)
	for cue in _players:
		_players[cue].bus = _bus
		_players[cue].volume_db = levels.get(cue, -5.0)

func start_plaza() -> void:
	if not _audible:
		return
	var samples := Samples.new(_rng)
	for cue in JUDGEMENTS + PLAZA_DB.keys():
		if not _bank.has(cue):
			_bank[cue] = samples.synthesize(cue)
		if not _players.has(cue):
			_player(cue, 1)
	_players.salvo.max_polyphony = 5
	_players.chitin.max_polyphony = 2
	for peal in range(1, 8):
		var cue := "trumpet%d" % peal
		if not _bank.has(cue):
			_bank[cue] = samples.trumpet(peal)
		_player(cue, 1)
	_rng.state = _pitch_state
	_combat_mix(PLAZA_DB)
	_players.wind.play()
	score(0.0, preload("res://antiphon.ogg"), -10.0)

func trumpet(peal: int) -> void:
	if not _audible:
		return
	_duck(5.1 if peal == 7 else 3.2)
	play("trumpet%d" % peal)

func judgement(peal: int) -> void:
	if peal == 7:
		for cue in JUDGEMENTS:
			play(cue)
	else:
		play(JUDGEMENTS[(peal - 1) % JUDGEMENTS.size()])

func start_ocean(deep: bool) -> void:
	if not _audible:
		return
	var samples := Samples.new(_rng)
	for cue in OCEAN_DB:
		if not _bank.has(cue):
			_bank[cue] = samples.synthesize(cue)
		if not _players.has(cue):
			_player(cue,1)
	if not _bank.has("seafloor"):
		var calls := VOICES + [COLOSSUS, PREDATOR]
		for i in calls.size():
			_bank[calls[i][0]] = samples.beast(i, false)
			_bank[calls[i][1]] = samples.beast(i, true)
		for cue in ["hull", "undertow", "seafloor"]:
			_bank[cue] = samples.synthesize(cue)
	_combat_mix(OCEAN_DB)
	_hymn = _stem(preload("res://drowned.ogg"), -36)
	_pressure = _stem(preload("res://pressure.ogg"), -36)
	_pursuit = _stem(preload("res://pursuit.ogg"), -80)
	_voice = _emitter(0, -3)
	_warning = _emitter(0, -3)
	_pipe = _emitter(45, -6)
	_pipe.unit_size = 12
	_players.win.stream = _bank.undertow
	_players.abyss.pitch_scale = 1.25
	if deep:
		submerge()
	else:
		score(0.0)
		_players.wind.play()
		_players.lapping.play()

func submerge() -> void:
	if not _audible:
		return
	if _music:
		set_process(false)
		_silence()
		_players.dive.play()
	_players.vent.pitch_scale = 0.68
	_start_depth()
	_players.snare.pitch_scale = 0.72
	_players.slide.pitch_scale = 0.8
	_players.toll.pitch_scale = 0.67

func _start_depth() -> void:
	_attack_left = 0.0
	_players.vent.play()
	_hymn.volume_db = -36
	_hymn.play()
	if _phase != 3:
		_pressure.volume_db = -36
		_pressure.play()
	_pursuit.volume_db = -80
	_pursuit.play()

func abyss_phase(phase: int, at: Vector3) -> void:
	if not _audible:
		return
	_phase = phase
	match phase:
		0:
			_voice.stop()
			if not _players.vent.playing:
				_start_depth()
		1:
			_voice.unit_size = 105
			_emit(_voice, COLOSSUS[0], at)
		2:
			_silence()
		3:
			_hymn.stream = preload("res://thanatos.ogg")
			_start_depth()
			_voice.max_db = -3
			_voice.unit_size = 160
			_emit(_voice, PREDATOR[0], at)

func whale(index: int, at: Vector3) -> void:
	if not _audible:
		return
	if index == 6:
		_silence()
	_voice.max_db = -3
	_voice.unit_size = 110 if index == 0 else 34
	_emit(_voice, "seafloor" if index == 6 else VOICES[index][0], at)

func surge(index: int, at: Vector3) -> void:
	if not _audible:
		return
	if index == 0 and _music and _music.playing:
		_duck(0.95)
	elif _players.vent.playing:
		_attack_left = 2.4
		_hymn.volume_db = minf(_hymn.volume_db, -26)
		_pressure.volume_db = minf(_pressure.volume_db, -26)
		_pursuit.volume_db = minf(_pursuit.volume_db, -24)
	else:
		return
	_voice.max_db = -17
	_pipe.max_db = -20
	_warning.unit_size = 130 if index == 0 or index == 6 else 85
	var calls: Array = VOICES[index] if index < 6 else (PREDATOR if _phase == 3 else COLOSSUS)
	_emit(_warning, calls[1], at)

func _mix_depth(delta: float, level: int, hush: bool) -> void:
	_attack_left = maxf(0, _attack_left - delta)
	var attack := smoothstep(0.0, 1.15, _attack_left)
	var depth := clampf((level - 1) / 5.0, 0.0, 1.0)
	var tempo := lerpf(0.89, 1.12, depth)
	if _phase == 0:
		tempo = 0.76
	elif _phase == 3:
		tempo = 0.84
	var rate := move_toward(_hymn.pitch_scale, tempo + attack * 0.18, delta * 0.64)
	if not is_equal_approx(rate, _hymn.pitch_scale):
		_hymn.pitch_scale = rate
		_pressure.pitch_scale = rate
		_pursuit.pitch_scale = rate
	var gain := 0.22 if _warning.playing or hush else (0.46 if _voice.playing else 1.0)
	var melody := 0.28 if _phase == 3 else lerpf(0.23, 0.06, depth)
	_fade(_hymn, melody * gain, delta)
	if _phase != 3:
		_fade(_pressure, lerpf(0.045, 0.23, depth) * gain, delta)
	_fade(_pursuit, maxf(0.0001, attack * (0.063 if _warning.playing else 0.2)), delta)
	if not _warning.playing and _pipe.max_db < -6:
		_voice.max_db = -3
		_pipe.max_db = -6

func _fade(player: AudioStreamPlayer, gain: float, delta: float) -> void:
	var level := player.volume_linear
	if not is_equal_approx(level, gain):
		player.volume_linear = move_toward(level, gain, delta * 0.46)

func dive_mix(delta: float, level: int, leaking: bool, eye: Vector3) -> void:
	if not _audible or not _players.vent.playing or _players.vent.stream_paused:
		return
	if _depth != level:
		_depth = level
		_players.vent.pitch_scale = 0.78 - 0.047 * level
	if leaking != _players.leak.playing:
		_players.leak.playing = leaking
	if _voice.playing:
		_voice.position = _voice.position.lerp(eye, minf(delta * 0.52, 1.0))
	_ambient_in -= delta
	var hush := (_breaths == 0 and _ambient_in < 1.7) or _pipe.playing
	_mix_depth(delta, level, hush)
	var bed: float = -49.0 if hush else OCEAN_DB.vent - level
	if _players.vent.volume_db != bed:
		_players.vent.volume_db = move_toward(_players.vent.volume_db, bed, delta * 38)
	if _ambient_in > 0 or _warning.playing or _voice.playing:
		return
	if _breaths == 0:
		var side := 1 if _rng.randi() % 2 else -1
		_emit(_pipe, "hull", eye + Vector3(side * 10, -5, _rng.randf_range(-6, 8)))
		_breaths = _rng.randi_range(1, 3)
		_ambient_in = _rng.randf_range(3.2, 4.7)
	else:
		_players.regulator.pitch_scale = _rng.randf_range(0.91, 1.02) + (0.28 if leaking else 0.0)
		_players.regulator.play()
		_breaths -= 1
		_ambient_in = _rng.randf_range(4.6, 6.2) / _players.regulator.pitch_scale

func _process(delta: float) -> void:
	if _players.wind.stream_paused:
		return
	if not _distant:
		_duck_left -= delta
		if _duck_left <= 0:
			_music.volume_db = move_toward(_music.volume_db, _score_db, delta * 12)
			if _music.volume_db == _score_db:
				set_process(false)
		return
	_distant_in -= delta
	if _distant_in <= 0:
		_distant.pitch_scale = _rng.randf_range(0.82, 1.04)
		_distant.play()
		_distant_in = _distant.stream.get_length() / _distant.pitch_scale + _rng.randf_range(4, 13)

func _exit_tree() -> void:
	if not _bus.is_empty():
		AudioServer.remove_bus(AudioServer.get_bus_index(_bus))

func _silence() -> void:
	for emitter in get_children():
		emitter.stop()

func play(cue: String) -> void:
	if not _audible:
		return
	if not _bus.is_empty() and cue in ["win", "loss"]:
		_siege = false
		set_process(false)
		_silence()
	elif _phase == 2:
		return
	elif cue == "brood":
		_players.dirge.play()
	elif cue == "shatter":
		_players.dirge.stop()
		_players.brood.stop()
		_players.sting.stop()
		_players.hive.stop()
	elif _siege:
		match cue:
			"step":
				cue = "gravel" if _outside else "tile"
			"crack":
				cue = "impact"
	var player := _players[cue]
	if cue in ["step", "crack", "hurt", "near", "tile", "gravel", "impact", "blade", "heavy", "stomp", "chitin"]:
		player.pitch_scale = _rng.randf_range(0.9, 1.1)
	elif cue in ["rifle", "marksman", "salvo"]:
		player.pitch_scale = _rng.randf_range(0.965, 1.035)
	player.play()

func _mix_air() -> void:
	_players.wind.volume_linear = db_to_linear(SIEGE_DB.wind) * (0.12 + 0.88 * _wind)
	_players.vent.volume_linear = db_to_linear(SIEGE_DB.vent) * (1.0 - 0.99 * _wind)

func advance_siege(delta: float, listener: Vector3, zombies: Array) -> void:
	if not _siege:
		return
	_outside = listener.z < -24 and absf(listener.x) < 6
	if _wind != float(_outside):
		_wind = move_toward(_wind, float(_outside), delta * 1.7)
		_mix_air()
	if not _outside:
		_pipe_in -= delta
		if _pipe_in <= 0:
			_pipe_in = _rng.randf_range(8, 19)
			var side := 1 if _rng.randi() % 2 else -1
			_emit(_pipe, "pipe", listener + Vector3(side * 3.8, 4.1, _rng.randf_range(-6, 6)))
	if _speaker:
		if _speaker.dead or not _voice.playing:
			_voice.stop()
			_speaker = null
		else:
			_voice.position = _speaker.position + Vector3.UP * 1.51
	_groan_in -= delta
	_scuff_in -= delta
	_scan_in -= delta
	if _scan_in > 0:
		return
	_scan_in = 0.1
	if _strides.size() != zombies.size():
		_strides.resize(zombies.size())
	var nearest
	var foot
	var voice_range := _voice.max_distance * _voice.max_distance
	var foot_range := _scuff.max_distance * _scuff.max_distance
	for i in zombies.size():
		var zombie = zombies[i]
		if zombie.dead:
			continue
		var distance := listener.distance_squared_to(zombie.position)
		if _groan_in <= 0 and distance < voice_range:
			nearest = zombie
			voice_range = distance
		var step := 1 + floori(zombie.stride / PI)
		if _strides[i] == step:
			continue
		if _strides[i] != 0 and _scuff_in <= 0 and distance < foot_range:
			foot = zombie
			foot_range = distance
		_strides[i] = step
	if nearest:
		_speaker = nearest
		var grunt := voice_range < 16 and _rng.randf() < 0.65
		var cry := "bark" if nearest.variant == Swarm.RUNNER or nearest.variant == Swarm.ASH else "call"
		_emit(_voice, "grunt" if grunt else cry, nearest.position + Vector3.UP * 1.51)
		_groan_in = _rng.randf_range(1.0 if grunt else 2.0, 3.3)
	if foot:
		_emit(_scuff, "scuff", foot.position)
		_scuff_in = _rng.randf_range(0.19, 0.33)

func _emit(player: AudioStreamPlayer3D, cue: String, position: Vector3) -> void:
	player.stream = _bank[cue]
	player.position = position
	player.pitch_scale = _rng.randf_range(0.84, 1.13)
	player.play()
