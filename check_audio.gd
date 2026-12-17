extends SceneTree

const Siege = preload("res://waves.gd")
const Swarm = preload("res://swarm.gd")
const Sound = preload("res://sound.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _check_sample(cue: String) -> void:
	var wave := Sound._bank[cue]
	var bytes := wave.data
	var peak := 0
	var tail := 0
	for i in range(0, bytes.size(), 2):
		var amplitude := absi(bytes.decode_s16(i))
		peak = maxi(peak, amplitude)
		if i > wave.mix_rate * 0.5:
			tail = maxi(tail, amplitude)
	_expect(peak > 4000 and peak < 32000, "Cisza lub przester: " + cue)
	if cue == "rifle" or cue == "marksman":
		_expect(tail > 700 and tail < peak, "Wybrzmienie: " + cue)
	if cue == "wind" or cue == "vent":
		_expect(wave.loop_mode == AudioStreamWAV.LOOP_FORWARD and wave.loop_end * 2 == bytes.size(), "Pętla: " + cue)
		_expect(absi(bytes.decode_s16(0) - bytes.decode_s16(bytes.size() - 2)) < 8000, "Trzask pętli: " + cue)

func _mix(capture: AudioEffectCapture) -> float:
	capture.clear_buffer()
	var count := roundi(AudioServer.get_mix_rate() * 0.08)
	var deadline := Time.get_ticks_msec() + 500
	while not capture.can_get_buffer(count):
		if Time.get_ticks_msec() > deadline:
			_expect(false, "Brak ramek z miksera: %d" % capture.get_frames_available())
			return 0.0
		OS.delay_msec(10)
		await process_frame
	var peak := 0.0
	for frame in capture.get_buffer(count):
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	return peak

func _run() -> void:
	var buses := AudioServer.bus_count
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 0.25
	AudioServer.add_bus_effect(0, capture)
	var game := Siege.new()
	var audio := game.sound
	audio._audible = true
	var start := Time.get_ticks_usec()
	root.add_child(game)
	game.set_physics_process(false)
	var level := Time.get_ticks_usec() - start
	_expect(audio._music.playing and audio._music.stream.loop,"Muzyka w pętli od wejścia do jaskini")
	game._set_state("pause")
	_expect(audio._music.stream_paused,"Pauza zatrzymuje muzykę")
	game._set_state("play")
	for cue in Sound.SIEGE_DB:
		_check_sample(cue)
	for cue in ["scuff", "pipe", "call", "bark", "grunt", "ward"]:
		_check_sample(cue)
	_expect(Sound._bank.marksman.get_length() > Sound._bank.rifle.get_length(), "Dłuższe echo karabinu wyborowego")
	_expect(Sound._bank.blade.data != Sound._bank.heavy.data, "Różne ostrza")
	var players := audio._players
	audio.play("step")
	audio.play("crack")
	_expect(players.tile.playing and players.impact.playing, "Krok na płytkach i odgłos trafienia")
	var vent := players.vent.volume_db
	var wind := players.wind.volume_db
	var zombie := Swarm.Zombie.new()
	zombie.position = Vector3(21, 0, 0)
	var dead := Swarm.Zombie.new()
	dead.dead = true
	var crowd := [zombie, dead]
	audio.advance_siege(0.6, Vector3.ZERO, crowd)
	_expect(not audio._voice.playing and not audio._scuff.playing, "Dalecy i martwi nie hałasują")
	zombie.position = Vector3(-3, 0, 2)
	audio.advance_siege(0.2, Vector3.ZERO, crowd)
	_expect(not audio._scuff.playing, "Bez szurania na postoju")
	zombie.stride += PI
	audio.advance_siege(0.2, Vector3.ZERO, crowd)
	await physics_frame
	await physics_frame
	_expect(audio._scuff.playing and audio._scuff.global_position == zombie.position, "But w miejscu kroku")
	_expect(audio._voice.playing and audio._voice.global_position.x == zombie.position.x, "Głos po lewej")
	game._set_state("pause")
	_expect(audio._voice.stream_paused and players.wind.stream_paused and players.vent.stream_paused, "Pauza przestrzeni i tła")
	audio._distant_in = 0
	await process_frame
	await process_frame
	_expect(not players.ward.playing, "Podczas pauzy nie rozlega się wycie")
	game._set_state("play")
	await process_frame
	_expect(not audio._voice.stream_paused and not players.wind.stream_paused and players.ward.playing, "Wznowienie dźwięków jaskini")
	zombie.position.x = 2
	zombie.stride += PI
	audio.advance_siege(0.11, Vector3.ZERO, crowd)
	_expect(audio._voice.global_position.x == 2 and audio._scuff.global_position.x == -3, "Głos podąża, odgłos kroku zostaje")
	zombie.dead = true
	audio.advance_siege(0.2, Vector3.ZERO, crowd)
	_expect(not audio._voice.playing, "Śmierć ucisza głos")

	audio.advance_siege(5, Vector3(0, 0, -26), crowd)
	audio.play("step")
	_expect(players.gravel.playing and players.vent.volume_db < vent and players.wind.volume_db > wind, "Przy wylocie: żwir i wiatr")
	_expect(not audio._pipe.playing, "Bez rur na zewnątrz")
	audio.advance_siege(5, Vector3(0, 0, -12), crowd)
	await physics_frame
	await physics_frame
	_expect(audio._pipe.playing and players.vent.volume_db >= vent, "Powrót pod ziemię: stuki i przeciąg")
	for cue in ["rifle", "marksman", "roar", "stomp", "snare", "spit", "toll"]:
		audio.play(cue)
	var peak := await _mix(capture)
	_expect(peak > 0.3 and peak < 1.0, "Szczyt miksu w walce: %f" % peak)
	audio.play("loss")
	_expect(players.loss.playing and not players.wind.playing and not players.vent.playing and not audio._pipe.playing and not players.ward.playing, "Porażka ucisza tło")
	game.free()
	_expect(AudioServer.bus_count == buses, "Powrót do menu zwalnia miks")
	await _mix(capture)
	var upper := Sound.new()
	root.add_child(upper)
	upper._audible = true
	upper.highland()
	_check_sample("belfry")
	upper._distant_in = 0
	await process_frame
	await process_frame
	players = upper._players
	_expect(players.wind.playing and players.belfry.playing, "Zamkowy dzwon i wiatr po wyjściu na wyspy")
	var ambience := await _mix(capture)
	_expect(ambience > 0.001 and ambience < 0.4, "Poziom tła w chmurach: %f" % ambience)
	upper.free()
	var sea := Sound.new()
	root.add_child(sea)
	sea._audible = true
	sea.start_ocean(false)
	players = sea._players
	for cue in ["abyss", "dive", "pulse"]:
		_check_sample(cue)
	sea.play("abyss")
	_expect(players.wind.playing and sea._music.playing and players.abyss.playing, "Ryk na tle wiatru i muzyki")
	sea.submerge()
	_expect(not players.wind.playing and not sea._music.playing and not players.abyss.playing, "Zanurzenie ucisza powierzchnię")
	_expect(players.vent.playing and players.dive.playing, "Szum głębi i bąble powietrza")
	for cue in ["pulse", "toll", "snare", "marksman", "impact"]:
		sea.play(cue)
	var sea_peak := await _mix(capture)
	_expect(sea_peak > 0.2 and sea_peak < 1.0, "Harpun podczas ataku oka: %f" % sea_peak)
	sea.play("win")
	_expect(players.win.playing and not players.vent.playing and not players.dive.playing, "Po zwycięstwie milknie ocean")
	sea.free()
	var forest := Sound.new()
	root.add_child(forest)
	forest._audible = true
	forest.forest()
	_expect(forest._music.playing and forest._music.stream.loop and forest._players.wind.playing,"Muzyka i wiatr od przebudzenia w lesie")
	_expect(not forest._voice.playing and not forest._scuff.playing,"Przed spotkaniem nie słychać jeszcze wołania i kroków łowców")
	forest.watcher(Vector3.LEFT*4,true)
	forest.watcher(Vector3.RIGHT*3,false)
	_expect(forest._voice.playing and forest._scuff.playing and forest._voice.position.x == -4 and forest._scuff.position.x == 3,"Wołanie i tupot z różnych kierunków")
	forest.warn("roar",Vector3.LEFT*10)
	forest.echo("elder",Vector3.RIGHT*3)
	_expect(forest._warning.playing and forest._warning.position.x == -10 and forest._echo.playing and forest._echo.position.x == 3,"Odpowiedź olbrzyma nie zagłusza ostrzeżenia o ciosie")
	for cue in ["bark", "lapping", "bough", "elder"]:
		_check_sample(cue)
	var town: Vector3 = Sound.Pilgrimage.TOWNS[0]
	var lake: Vector3 = Sound.Pilgrimage.LAKES[0]
	var foot: Vector3 = Sound.Elders.POSITIONS[3]
	forest._players.wind.stream_paused = true
	forest.trail(20, town)
	_expect(not forest._trail.playing, "Podczas pauzy nie rozlega się krzyk w obozie")
	forest._players.wind.stream_paused = false
	forest.trail(0.1, town)
	var tower := forest._trail.position
	forest.trail(20, lake)
	_expect(forest._trail.playing and forest._trail.stream == Sound._bank.call and forest._trail.position == tower, "Wejście nad jezioro nie ucina ani nie przenosi okrzyku")
	forest._trail.stop()
	forest.trail(20, lake + Vector3.RIGHT * 54)
	_expect(forest._trail.stream == Sound._bank.lapping and forest._trail.position.x == lake.x, "Plusk dobiega z jeziora, nie z drogi")
	forest._trail.stop()
	forest.trail(20, foot + Vector3.LEFT * 27)
	_expect(forest._trail.stream == Sound._bank.elder and forest._trail.position.x == foot.x and forest._trail.position.y > foot.y, "Oddech olbrzyma nad drogą")
	forest.free()
	var restart := Sound.new()
	root.add_child(restart)
	restart._audible = true
	start = Time.get_ticks_usec()
	restart.start_siege()
	var warm := Time.get_ticks_usec() - start
	restart.free()
	_expect(AudioServer.bus_count == buses, "Zmiana poziomów zwalnia miksy")
	await _mix(capture)
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	print("AUDIO: failed=%d level_us=%d warm_us=%d peak=%.3f ambience=%.3f" % [failures, level, warm, peak, ambience])
	quit(int(failures > 0))
