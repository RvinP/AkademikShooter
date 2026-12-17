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
	if cue in ["rifle", "marksman", "salvo"]:
		_expect(tail > 700 and tail < peak, "Wybrzmienie: " + cue)
	if cue in ["wind", "vent", "leak", "dirge"]:
		_expect(wave.loop_mode == AudioStreamWAV.LOOP_FORWARD and wave.loop_end * 2 == bytes.size(), "Pętla: " + cue)
		_expect(absi(bytes.decode_s16(0) - bytes.decode_s16(bytes.size() - 2)) < 8000, "Trzask pętli: " + cue)

func _mix(capture: AudioEffectCapture) -> float:
	var channels := await _stereo(capture)
	return maxf(channels.x, channels.y)

func _stereo(capture: AudioEffectCapture) -> Vector2:
	capture.clear_buffer()
	var count := roundi(AudioServer.get_mix_rate() * 0.08)
	var deadline := Time.get_ticks_msec() + 500
	while not capture.can_get_buffer(count):
		if Time.get_ticks_msec() > deadline:
			_expect(false, "Brak ramek z miksera: %d" % capture.get_frames_available())
			return Vector2.ZERO
		OS.delay_msec(10)
		await process_frame
	var peak := Vector2.ZERO
	for frame in capture.get_buffer(count):
		peak = peak.max(frame.abs())
	return peak

func _hear_score(audio: Sound, track: AudioStreamPlayer, capture: AudioEffectCapture, label: String) -> void:
	var others := []
	for emitter in audio.get_children():
		if emitter != track and emitter.playing:
			emitter.stream_paused = true
			others.append(emitter)
	await _mix(capture)
	var peak := 0.0
	for i in 4:
		peak = maxf(peak, await _mix(capture))
	_expect(track.playing and track.stream.loop and peak > 0.002 and peak < 0.4, "%s: %f" % [label, peak])
	for emitter in others:
		emitter.stream_paused = false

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
	await _plaza(capture)
	await _ocean(capture)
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

func _plaza(capture: AudioEffectCapture) -> void:
	var buses := AudioServer.bus_count
	_expect(not Sound._bank.has("trumpet1"), "Trąby powstają dopiero na placu")
	var game := preload("res://plaza.gd").new()
	var audio := game.sound
	audio._audible = true
	root.add_child(game)
	game.set_physics_process(false)
	var players := audio._players
	var heard := {}
	var hazards := ["fissure", "shockwave", "firefall"]
	await _hear_score(audio, audio._music, capture, "Chór przed pierwszą trąbą")
	var choir := audio._music.volume_db
	for peal in range(1, 8):
		var cue := "trumpet%d" % peal
		_check_sample(cue)
		audio.trumpet(peal)
		_expect(audio._music.volume_db < choir, "Chór ustępuje trąbie %d" % peal)
		var horn := players[cue]
		var fingerprint := hash(horn.stream.data)
		_expect(not heard.has(fingerprint), "Powtórzona trąba: %d" % peal)
		heard[fingerprint] = true
		var peak := await _mix(capture)
		_expect(horn.playing and peak > 0.08 and peak < 1, "Trąba %d od początku ostrzeżenia: %f" % [peal, peak])
		if peal == 1:
			game._set_state("pause")
			audio._process(8.0)
			await _mix(capture)
			_expect(await _mix(capture) < 0.001 and audio._music.volume_db < choir, "Pauza zatrzymuje trąbę, wiatr i powrót chóru")
			game._set_state("play")
			_expect(await _mix(capture) > 0.08, "Trąba wybrzmiewa po wznowieniu")
			audio._process(5.0)
			_expect(audio._music.volume_db == choir, "Po trąbie wraca pełny chór")
		horn.stop()
		audio.judgement(peal)
		peak = await _mix(capture)
		_expect(peak > 0.12 and peak < 1, "Uderzenie %d: %f" % [peal, peak])
		for i in hazards.size():
			var hazard: String = hazards[i]
			var expected := peal == 7 or peal == i + 1 or peal == i + 4
			_expect(players[hazard].playing == expected, "Rodzaj uderzenia %d: %s" % [peal, hazard])
			players[hazard].stop()
		_expect(not players.deluge.playing, "Trąba %d nie rozpoczyna potopu" % peal)
	for cue in hazards + ["dirge", "salvo", "chitin", "brood", "sting", "hive", "shatter", "deluge"]:
		_check_sample(cue)
	audio.play("brood")
	audio.play("sting")
	audio.play("hive")
	audio.play("salvo")
	audio.play("chitin")
	var battle := await _mix(capture)
	_expect(players.dirge.playing and players.brood.playing and audio._music.playing and not players.deluge.playing, "Królowa wchodzi przy dźwięku bębnów i chóru, bez potopu")
	_expect(battle > 0.12 and battle < 1, "Poziom salwy i ataku królowej: %f" % battle)
	game._set_state("pause")
	_expect(players.dirge.stream_paused and players.sting.stream_paused and players.hive.stream_paused, "Pauza bębnów, żądła i roju")
	game._set_state("play")
	_expect(await _mix(capture) > 0.01, "Po pauzie walka znów jest słyszalna")
	audio.play("shatter")
	_expect(not players.dirge.playing and not players.hive.playing and not players.sting.playing, "Śmierć królowej ucisza bębny i ostrzeżenia")
	audio.play("deluge")
	_expect(players.shatter.playing and players.deluge.playing, "Potop narasta po pęknięciu pancerza")
	var flood := Sound._bank.deluge
	var bytes := flood.data
	var early := 0
	var late := 0
	for i in flood.mix_rate:
		early += absi(bytes.decode_s16(2 * i))
		late += absi(bytes.decode_s16(2 * (3 * flood.mix_rate + i)))
	_expect(late > 3 * early, "Narastający szum ściany wody")
	game._set_state("pause")
	_expect(players.deluge.stream_paused, "Pauza zatrzymuje falę")
	game._set_state("play")
	audio.play("loss")
	_expect(players.loss.playing and not players.deluge.playing and not players.wind.playing and not audio._music.playing, "Klęska ucisza potop i chór")
	game.free()
	_expect(AudioServer.bus_count == buses, "Opuszczenie placu zwalnia miks")

func _ocean(capture: AudioEffectCapture) -> void:
	var game := preload("res://ocean.gd").new()
	var sea := game.sound
	sea._audible = true
	root.add_child(game)
	game.set_physics_process(false)
	var eye := game.camera.global_position
	var players := sea._players
	for cue in ["abyss", "dive", "pulse", "hull", "regulator", "leak", "seafloor", "undertow"]:
		_check_sample(cue)
	sea.play("abyss")
	sea.whale(0, eye + Vector3.FORWARD * 120)
	sea.surge(0, eye + Vector3.FORWARD * 120)
	await physics_frame
	_expect(players.wind.playing and sea._music.playing and players.abyss.playing, "Ryk na tle wiatru i muzyki")
	sea.submerge()
	_expect(not players.wind.playing and not sea._music.playing and not players.abyss.playing, "Zanurzenie ucisza powierzchnię")
	_expect(not sea._voice.playing and not sea._warning.playing, "Macki nie ścigają nurka w głębinę")
	_expect(players.vent.playing and players.dive.playing, "Szum głębi i bąble powietrza")
	sea.dive_mix(3, 1, false, eye)
	_expect(players.regulator.playing and not players.leak.playing, "Oddech bez syku przy pełnej szczelności")
	var shallow := players.vent.pitch_scale
	await _hear_score(sea, sea._hymn, capture, "Motyw pod wodą")
	var slow := sea._hymn.pitch_scale
	_expect(sea._hymn.volume_db > sea._pressure.volume_db, "Na płyciźnie melodia nad pulsem")
	sea.dive_mix(7, 5, true, eye)
	await physics_frame
	_expect(players.vent.pitch_scale < shallow and players.vent.volume_db < -35, "Coraz niższy szum i cisza przed trzaskiem")
	_expect(sea._hymn.pitch_scale > slow and sea._pressure.volume_db > sea._hymn.volume_db, "Głębiej szybszy puls przejmuje melodię")
	var steady := sea._hymn.pitch_scale
	_expect(sea._pipe.playing and sea._pipe.position.x != eye.x, "Trzask kadłuba z boku nurka")
	sea.whale(1, eye + Vector3.FORWARD * 72)
	sea.surge(1, eye + Vector3.FORWARD * 40)
	await physics_frame
	await physics_frame
	game._set_state("pause")
	sea.dive_mix(10, 5, false, eye)
	_expect(players.leak.stream_paused and sea._voice.stream_paused and sea._warning.stream_paused and sea._pipe.stream_paused, "Pauza zatrzymuje syk, bestię i wrak")
	_expect(sea._hymn.stream_paused and sea._pressure.stream_paused and sea._pursuit.stream_paused, "Pauza zatrzymuje wszystkie głosy muzyki")
	await _mix(capture)
	_expect(await _mix(capture) < 0.001, "Cisza na pauzie w głębinie")
	game._set_state("play")
	sea.dive_mix(0.5, 5, true, eye)
	_expect(players.leak.playing and sea._voice.position.distance_to(eye) < 72, "Po wznowieniu słychać syk, głos się zbliża")
	_expect(sea._hymn.pitch_scale > steady and sea._pursuit.volume_linear > 0.04, "Po pauzie nadal słychać zmianę rytmu ataku")
	await _hear_score(sea, sea._pursuit, capture, "Rytm pościgu")
	sea.dive_mix(0.1, 5, false, eye)
	_expect(not players.leak.playing, "Uszczelnienie natychmiast ucisza syk")
	for cue in ["pulse", "toll", "snare", "marksman", "impact"]:
		sea.play(cue)
	var sea_peak := await _mix(capture)
	_expect(sea_peak > 0.2 and sea_peak < 1.0, "Harpun podczas ataku oka: %f" % sea_peak)
	sea.dive_mix(2.6, 5, false, eye)
	_expect(sea._pursuit.volume_linear < 0.001 and is_equal_approx(sea._hymn.pitch_scale, steady), "Po ataku wraca tempo głębiny")
	sea.dive_mix(0.1, 5, true, eye)
	sea.play("loss")
	sea.dive_mix(7, 5, true, eye)
	_expect(players.loss.playing and not players.leak.playing and not sea._voice.playing and not players.vent.playing, "Po śmierci nie wraca oddech ani syk")
	_expect(not sea._hymn.playing and not sea._pursuit.playing and not sea._pressure.playing, "Po śmierci nie wraca muzyka")
	game.free()

	var listener := Camera3D.new()
	root.add_child(listener)
	sea = Sound.new()
	root.add_child(sea)
	sea._audible = true
	sea.start_ocean(true)
	players = sea._players
	_expect(players.vent.playing and not players.dive.playing and not players.wind.playing, "Powrót do walki pod wodą bez ponownego skoku z powierzchni")
	var heard := {}
	for i in Sound.VOICES.size():
		var side := -1 if i % 2 == 0 else 1
		var distance := 120 if i == 0 else 45
		sea.whale(i, Vector3.RIGHT * side * distance)
		await physics_frame
		await physics_frame
		await _mix(capture)
		var channels := await _stereo(capture)
		var near := channels.x if side < 0 else channels.y
		var far := channels.y if side < 0 else channels.x
		_expect(near > 0.016 and near > far * 1.2, "Kierunek głosu %d: %s" % [i, channels])
		sea.surge(i, Vector3.LEFT * side * distance)
		await physics_frame
		await physics_frame
		var attack := await _stereo(capture)
		_expect((attack.y if side < 0 else attack.x) > 0.035, "Słyszalne ostrzeżenie %d: %s" % [i, attack])
		for emitter in [sea._voice, sea._warning]:
			var fingerprint := hash(emitter.stream.data)
			_expect(not heard.has(fingerprint), "Powtórzony głos lub ostrzeżenie: %d" % i)
			heard[fingerprint] = true
		for cue in Sound.VOICES[i]:
			_check_sample(cue)
		sea._warning.stop()
	sea.dive_mix(0.02, 6, true, Vector3.ZERO)
	sea.whale(6, Vector3.FORWARD * 10)
	sea.dive_mix(7, 6, true, Vector3.ZERO)
	await physics_frame
	_expect(sea._voice.playing and not players.leak.playing and not players.vent.playing, "Na dnie zostaje tylko głos z głębi")
	_expect(not sea._hymn.playing and not sea._pressure.playing and not sea._pursuit.playing, "Muzyka gaśnie przy odsłonięciu oka")
	var point := Vector3.FORWARD * 55
	sea.abyss_phase(0, point)
	sea.dive_mix(0.6, 6, false, Vector3.ZERO)
	await _hear_score(sea, sea._pressure, capture, "Puls wraca przy otwartym oku")
	var theme := sea._hymn.stream
	for cue in Sound.COLOSSUS + Sound.PREDATOR:
		_check_sample(cue)
	for phase: int in [1, 3]:
		sea.abyss_phase(phase, point)
		sea.dive_mix(0.6, 6, false, Vector3.ZERO)
		await physics_frame
		await physics_frame
		if phase == 3:
			_expect(sea._hymn.stream != theme and not sea._pressure.playing, "Inna pieśń z ciemności")
			await _hear_score(sea, sea._hymn, capture, "Muzyka drugiego drapieżnika")
		for side: int in [-1, 1]:
			var target := Vector3.RIGHT * side * 57
			sea.surge(6, target)
			await physics_frame
			await physics_frame
			var stereo := await _stereo(capture)
			var near := stereo.x if side < 0 else stereo.y
			var far := stereo.y if side < 0 else stereo.x
			_expect(near > 0.035 and near > far * 1.1, "Ponowny atak z właściwej strony, faza %d: %s" % [phase, stereo])
		for emitter in [sea._voice, sea._warning]:
			var fingerprint := hash(emitter.stream.data)
			_expect(not heard.has(fingerprint), "Nowy głos i sygnał ataku, faza %d" % phase)
			heard[fingerprint] = true
		if phase == 1:
			sea.abyss_phase(2, point)
			sea.play("impact")
			sea.surge(6, point)
			sea.dive_mix(9, 6, true, Vector3.ZERO)
			await _mix(capture)
			_expect(await _mix(capture) < 0.001, "Po upadku kolosa pełna cisza mimo trafienia i nieszczelności")
	sea.play("win")
	_expect(players.win.playing and not sea._voice.playing and not players.vent.playing and not players.dive.playing and not sea._hymn.playing and not sea._pursuit.playing, "Po zwycięstwie milknie ocean")
	sea.free()
	listener.free()
