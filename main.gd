extends Node3D

const Figure = preload("res://figure.gd")
const Forest = preload("res://primeval.gd")
const Hud = preload("res://hud.gd")

var gallery := Camera3D.new()
var hud := Hud.new()
var model: Figure
var state := "title"
var distance_index := 1
var neutral := false
var contact := true
var moving := true

func _ready() -> void:
	add_child(Forest.new())
	add_child(gallery)
	var bounce := DirectionalLight3D.new()
	bounce.light_cull_mask = Figure.CAST_LAYER
	bounce.light_color = Color("ffe6d2")
	bounce.light_energy = 0.85
	bounce.light_specular = 0.32
	bounce.rotation_degrees = Vector3(-16, -32, 0)
	add_child(bounce)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	hud.setup_menu()
	_set_state("title")
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().has("--shots"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _show_model(index: int) -> void:
	var turn := model.turn if model else 0.0
	if model:
		model.free()
	model = Figure.new(posmod(index, Figure.CAST.size()), true)
	model.turn = turn
	add_child(model)

func _turn_model(angle: float, delta := 0.0) -> void:
	model.turn = fposmod(model.turn + angle, TAU)
	model.pose(delta if moving else 0.0, gallery.position, moving)
	hud.queue_redraw()

func _frame_model() -> void:
	var distance: float = [1.36, 3.2, 6.0][distance_index]
	gallery.position = Vector3(0, 1.56, distance)
	gallery.fov = 45
	gallery.look_at(Vector3.UP * (model.height - 0.345 if distance_index == 0 else 0.92))
	model.pose(0, gallery.position, moving)
	model.compare(neutral, contact)
	hud.queue_redraw()

func _set_state(next: String) -> void:
	var previous := state
	state = next
	if state == "lab":
		if not model:
			_show_model(0)
		model.show()
		_frame_model()
	else:
		if model:
			model.hide()
		gallery.position = Vector3(3, 1.35, 2.9)
		gallery.rotation = Vector3(0.1, 0.67, 0)
		gallery.fov = 56
	hud.sync_menu(previous)
	hud.queue_redraw()

const LEVELS := {
	KEY_1: "res://prologue.tscn",
	KEY_2: "res://descent.tscn",
	KEY_3: "res://canopy.tscn",
	KEY_4: "res://waves.tscn",
	KEY_5: "res://ocean.tscn",
	KEY_6: "res://plaza.tscn",
	KEY_7: "res://ocean.tscn"
}
var immortal := false

func menu_action(key: Key) -> void:
	if state == "levels":
		if key in LEVELS:
			var level = load(LEVELS[key]).instantiate()
			level.testing = true
			level.immortal = immortal
			if key == KEY_7:
				level.abyss_test = true
			get_tree().change_scene_to_node(level)
		elif key == KEY_I:
			immortal = not immortal
			hud.sync_immunity()
		elif key == KEY_ESCAPE:
			_set_state("title")
		return
	if state != "title":
		if key == KEY_ESCAPE or (key == KEY_TAB and state == "lab"):
			_set_state("title")
		return
	match key:
		KEY_F: get_tree().change_scene_to_file("res://prologue.tscn")
		KEY_T: _set_state("levels")
		KEY_F1: _set_state("help")
		KEY_TAB: _set_state("lab")
		KEY_ESCAPE: get_tree().quit()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = KEY_ESCAPE if preload("res://bindings.gd").escape(event) else event.keycode
	if key == KEY_ESCAPE or (key == KEY_TAB and state in ["title","lab"]):
		get_viewport().set_input_as_handled()
		menu_action(key)
	elif state == "lab":
		match key:
			KEY_LEFT: _show_model(model.identity - 1)
			KEY_RIGHT: _show_model(model.identity + 1)
			KEY_1, KEY_2, KEY_3: distance_index = key - KEY_1
			KEY_H:
				Figure.hero = not Figure.hero
				model.load_visual()
			KEY_L: neutral = not neutral
			KEY_C: contact = not contact
			KEY_SPACE: moving = not moving
			_: return
		get_viewport().set_input_as_handled()
		_frame_model()
	elif (state == "title" and key in [KEY_F,KEY_F1,KEY_T]) or (state == "levels" and (key in LEVELS or key == KEY_I)):
		get_viewport().set_input_as_handled()
		menu_action(key)

func _unhandled_input(event: InputEvent) -> void:
	if state == "lab" and event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn_model(event.relative.x * 0.01)

func _physics_process(delta: float) -> void:
	if state != "lab":
		return
	var spin := int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
	if spin:
		_turn_model(spin * PI * delta, delta)
	elif moving:
		model.pose(delta, gallery.position, true)
