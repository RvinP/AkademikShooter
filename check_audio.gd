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
	_expect(audio._music.playing and audio._music.stream.loop,"Muzyka w pętli od wejścia do akademika")
	game._set_state("pause")
	_expect(audio._music.stream_paused,"Pauza zatrzymuje muzykę")
	game._set_state("play")
	for cue in Sound.SIEGE_DB:
		_check_sample(cue)
	for cue in ["scuff", "pipe", "groan", "grunt", "ward"]:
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
	var pending := Swarm.Zombie.new()
	pending.arrival = Swarm.Arrival.new()
	var crowd := [pending, zombie, dead]
	audio.advance_siege(0.6, Vector3.ZERO, crowd)
	_expect(not audio._voice.playing and not audio._scuff.playing, "Dalecy, martwi i oczekujący nie hałasują")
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
	_expect(not audio._voice.stream_paused and not players.wind.stream_paused and players.ward.playing, "Wznowienie dźwięków szpitala")
	zombie.position.x = 2
	zombie.stride += PI
	audio.advance_siege(0.11, Vector3.ZERO, crowd)
	_expect(audio._voice.global_position.x == 2 and audio._scuff.global_position.x == -3, "Głos podąża, odgłos kroku zostaje")
	zombie.dead = true
	audio.advance_siege(0.2, Vector3.ZERO, crowd)
	_expect(not audio._voice.playing, "Śmierć ucisza głos")
	audio.advance_siege(5, Vector3(0, 24, 14), crowd, true)
	_expect(players.wind.volume_db > wind and players.vent.volume_db < vent and not audio._pipe.playing,"Dach: wiatr zamiast rur i wentylacji")
	audio.advance_siege(5, Vector3(0, 0, -26), crowd)
	audio.play("step")
	_expect(players.gravel.playing and players.vent.volume_db < vent and players.wind.volume_db > wind, "Podwórze: żwir i wiatr")
	_expect(not audio._pipe.playing, "Bez rur na zewnątrz")
	audio.advance_siege(5, Vector3(34, 0, -26), crowd)
	await physics_frame
	await physics_frame
	_expect(audio._pipe.playing and players.vent.volume_db >= vent, "Powrót do skrzydła: rury i wentylacja")
	for cue in ["rifle", "marksman", "roar", "stomp", "snare", "spit", "toll"]:
		audio.play(cue)
	var peak := await _mix(capture)
	_expect(peak > 0.3 and peak < 1.0, "Szczyt miksu w walce: %f" % peak)
	audio.play("loss")
	_expect(players.loss.playing and not players.wind.playing and not players.vent.playing and not audio._pipe.playing and not players.ward.playing, "Porażka ucisza tło")
	game.free()
	_expect(AudioServer.bus_count == buses, "Powrót do menu zwalnia miks")
	var village := Sound.new()
	root.add_child(village)
	village._audible = true
	village.play("step")
	_expect(village._players.step.playing, "Po Oblężeniu stary krok działa w pozostałych trybach")
	village.start_siege(false)
	_check_sample("belfry")
	village._distant_in = 0
	await process_frame
	await process_frame
	village.play("step")
	players = village._players
	_expect(players.gravel.playing and players.wind.playing and players.belfry.playing and not players.vent.playing, "Wieś: żwir, wiatr i odległy dzwon")
	_expect(players.belfry.volume_db < players.toll.volume_db - 10, "Dzwon wsi nie zagłusza ostrzeżenia Dzwonnika")
	village.play("win")
	_expect(players.win.playing and not players.wind.playing and not players.belfry.playing, "Zwycięstwo ucisza wieś")
	village.free()
	var shipyard := Sound.new()
	root.add_child(shipyard)
	shipyard._audible = true
	shipyard.start_siege(false, true)
	_check_sample("hull")
	shipyard._distant_in = 0
	await process_frame
	await process_frame
	players = shipyard._players
	_expect(players.wind.playing and players.hull.playing and not players.vent.playing, "Stocznia: wiatr i jęk stali bez hordy")
	var ambience := await _mix(capture)
	_expect(ambience > 0.005 and ambience < 0.2, "Poziom tła w stoczni: %f" % ambience)
	for cue in Sound.FLOOD_DB:
		_check_sample(cue)
	shipyard.flood("alarm")
	_expect(players.alarm.playing and not players.hull.playing, "Syrena przerywa odgłosy portu")
	shipyard.flood("abyss")
	shipyard.flood("dive")
	_expect(not shipyard._music.playing,"Pod wodą słychać puls zamiast muzyki")
	_expect(players.dive.playing and not players.wind.playing and not players.abyss.playing, "Zanurzenie odcina odgłosy z powierzchni")
	shipyard.free()
	var forest := Sound.new()
	root.add_child(forest)
	forest._audible = true
	forest.forest()
	_expect(forest._music.playing and forest._music.stream.loop and forest._players.wind.playing,"Muzyka i wiatr od przebudzenia w lesie")
	_expect(not forest._voice.playing and not forest._scuff.playing,"Przed spotkaniem nie słychać jeszcze wołania i kroków łowców")
	forest.watcher(Vector3.LEFT*4,true)
	forest.watcher(Vector3.RIGHT*3,false)
	_expect(forest._voice.playing and forest._scuff.playing and forest._voice.position.x == -4 and forest._scuff.position.x == 3,"Wołanie i tupot z różnych kierunków")
	forest.free()
	var restart := Sound.new()
	root.add_child(restart)
	restart._audible = true
	start = Time.get_ticks_usec()
	restart.start_siege(true)
	var warm := Time.get_ticks_usec() - start
	restart.free()
	_expect(AudioServer.bus_count == buses, "Zmiana poziomów zwalnia miksy")
	await _mix(capture)
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	print("AUDIO: failed=%d level_us=%d warm_us=%d peak=%.3f ambience=%.3f" % [failures, level, warm, peak, ambience])
	quit(int(failures > 0))
