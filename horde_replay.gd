@abstract
extends SceneTree

@abstract func _run() -> void

var game
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _event(code: int, down: bool) -> void:
	var input := InputEventKey.new()
	input.keycode = code
	input.physical_keycode = code
	input.pressed = down
	Input.parse_input_event(input)
	Input.flush_buffered_events()

func _press(code: int) -> void:
	_event(code, true)
	_event(code, false)

func _click() -> void:
	for down in [true, false]:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = down
		Input.parse_input_event(button)
		Input.flush_buffered_events()

func _hold(seconds: float) -> void:
	for n in roundi(60 * seconds):
		await physics_frame

func _look(at: Vector3, seconds: float) -> void:
	var line: Vector3 = at - game.camera.global_position
	var yaw: float = game.player.rotation.y
	var tilt: float = game.pitch
	var steps := roundi(60 * seconds)
	for n in steps:
		var f := smoothstep(0.0, 1.0, (n + 1.0) / steps)
		var h := lerp_angle(yaw, atan2(-line.x, -line.z), f)
		var v := lerpf(tilt, asin(line.normalized().y), f)
		var mouse := InputEventMouseMotion.new()
		mouse.relative = Vector2(angle_difference(h,game.player.rotation.y), game.pitch - v) / 0.0025
		root.push_input(mouse, true)
		await physics_frame

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("%s | %s" % [label, current_scene])

func _enter(code: int) -> bool:
	var before := current_scene
	_press(code)
	for frame in 6:
		await process_frame
		if current_scene and current_scene != before:
			game = current_scene
			await physics_frame
			return true
	_expect(false, "Brak przejścia po " + OS.get_keycode_string(code))
	return false

func _siege() -> bool:
	if not await _enter(KEY_F):
		return false
	for route in ["prologue", "descent"]:
		_expect(game.scene_file_path == "res://%s.tscn" % route, "Wejście na szlak: " + route)
		_press(KEY_ESCAPE)
		if not await _enter(KEY_ENTER):
			return false
	return game.scene_file_path == "res://waves.tscn"

func _pulse() -> void:
	var before: int = game.charges
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_RIGHT
	button.pressed = true
	root.push_input(button, true)
	await physics_frame
	button.pressed = false
	root.push_input(button, true)
	await physics_frame
	_expect(game.charges < before, "Zużycie ładunku Supernowej")

func _primary(down: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = down
	root.push_input(mouse, true)

func _dash(x: float, z: float, jump := false, equip := 0) -> void:
	if game.state != "play":
		return
	await _look(Vector3(x, game.camera.global_position.y, z), 0.13)
	_event(KEY_W, true)
	var height := 0.0
	var switched := false
	for tick in 200:
		var offset: Vector3 = Vector3(x, 0, z) - game.player.position
		if game.state != "play" or Vector2(offset.x, offset.z).length() < 0.82:
			break
		if jump and tick == 6:
			_event(KEY_SPACE, true)
		if jump and tick == 10:
			_event(KEY_SPACE, false)
		if equip and not switched and game.unlocked[equip - KEY_1]:
			_press(KEY_1 + game.hotbar.find(equip - KEY_1))
			switched = true
		var mouse := InputEventMouseMotion.new()
		mouse.relative.x = angle_difference(atan2(-offset.x, -offset.z), game.player.rotation.y) / 0.0025
		root.push_input(mouse, true)
		await physics_frame
		height = maxf(height, game.player.position.y)
	_event(KEY_W, false)
	if jump:
		_event(KEY_SPACE, false)
		_expect(height > 0.35, "Skok w biegu")
	if equip:
		_expect(switched and game.slot == equip - KEY_1, "Zmiana sprzętu w biegu: " + OS.get_keycode_string(equip))
	print("WAVES: %s | t=%.2f | hp=%d | charges=%d | living=%d" % [game.player.position, game.elapsed, game.life, game.charges, game.swarm.living])
