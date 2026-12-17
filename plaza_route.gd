@abstract
extends "res://horde_replay.gd"

var frames := OS.get_cmdline_user_args().has("--frames")

func _frame(label: String) -> void:
	if not frames:
		return
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	var path := "res://.ai/plaza-%s.png" % label
	_expect(image != null and not image.is_empty() and image.save_png(path) == OK,"Zapis klatki: " + path)

func _survive_plaza() -> bool:
	if game.scene_file_path != "res://plaza.tscn" or game.state != "play" or not game.testing or game.immortal:
		_expect(false,"Wejście na Złoty plac bez ochrony")
		return false
	if frames and (DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.ai")) != OK):
		_expect(false,"--frames wymaga renderowania z grafiką i zapisu do .ai/")
		return false
	await _look(Vector3(0,12,-36),0.65)
	await _hold(0.35)
	_frame("church")
	for number in range(1,8):
		if current_scene != game or game.peal != number:
			_expect(false,"Pominięta trąba: %d" % number)
			return false
		if not await _reach_refuge(number):
			return false
		if not await _weather_peal(number):
			return false
	for tick in 60:
		if current_scene:
			break
		await physics_frame
	if not current_scene or current_scene.scene_file_path != "res://ocean.tscn":
		_expect(false,"Potop sam przenosi na ocean")
		return false
	game = current_scene
	await _hold(0.8)
	_expect(game.state == "play" and game.testing and not game.immortal,"Po lądowaniu i trąbach ocean bez ochrony")
	_expect(game.encounter == 0 and not game.deep and game.stage.health > 0,"Spotkanie z pierwszym lewiatanem na powierzchni")
	_frame("ocean")
	return true

func _reach_refuge(number: int) -> bool:
	var target: Vector3 = game.refuge
	target.y = game.camera.global_position.y
	await _look(target,0.55)
	_event(KEY_W,true)
	for tick in 300:
		if current_scene != game or game.player.position.distance_to(game.refuge) < 1.0:
			break
		await physics_frame
	_event(KEY_W,false)
	if current_scene != game or game.peal != number or game.player.position.distance_to(game.refuge) > game.radius:
		_expect(false,"Dobiegnięcie do schronienia: %d" % number)
		return false
	await _look(Vector3(0,5,-36),0.75)
	return true

func _weather_peal(number: int) -> bool:
	var warned := false
	var struck := false
	var flooded := false
	for tick in 900:
		if current_scene != game or game.peal != number:
			_expect(warned and struck,"Ostrzeżenie i uderzenie trąby %d" % number)
			_expect(flooded == (number == 7),"Potop tylko po siódmej trąbie")
			return warned and struck and flooded == (number == 7)
		if game.state != "play" or game.immortal or game.life != 100:
			_expect(false,"Bez obrażeń i ochrony przy trąbie %d" % number)
			return false
		if not warned and game.warning >= 0.8 and game.surge == 0:
			warned = true
			if number == 2:
				_frame("shockwave")
			elif number == 3:
				_frame("fire")
		if not struck and game.surge > 0:
			_expect(warned,"Ostrzeżenie przed uderzeniem %d" % number)
			struck = true
			print("PLAZA: %d | t=%.2f | hp=%d" % [number,game.elapsed,game.life])
		if not flooded and game.flood >= 0.5:
			_expect(struck and number == 7,"Woda po ostatnim uderzeniu")
			flooded = true
			_frame("flood")
		await physics_frame
	_expect(false,"Brak przejścia po trąbie %d" % number)
	return false
