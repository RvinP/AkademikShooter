extends Node3D

const Figure = preload("res://figure.gd")
const Dorm = preload("res://dorm.gd")
const Routes = preload("res://routes.gd")
const Gear = preload("res://gear.gd")
const Sound = preload("res://sound.gd")
const Hud = preload("res://hud.gd")
const Beast = preload("res://beast.gd")
const Finals = preload("res://finals.gd")
const CAPACITY = [6, 2, 4]
const LOAD_TIME = [1.15, 1.8, 1.35]
const ROUND_TIME := 240.0
const EXAM_TIME := 4.0
const EXAMS := ["I", "II", "III"]
const STARTS = [Vector3(0.65,0,-0.5), Vector3(-0.45,0,-5), Vector3(3.2,0,-5), Vector3(0.5,0,-11)]

var dorm := Dorm.new()
var player := CharacterBody3D.new()
var camera := Camera3D.new()
var gallery := Camera3D.new()
var light := OmniLight3D.new()
var bounce := DirectionalLight3D.new()
var gear := Gear.new()
var sound := Sound.new()
var hud := Hud.new()
var crowd := Node3D.new()
var actors: Array[Figure] = []
var doors: Array[StaticBody3D] = []
var routes: Routes
var model: Figure
var state := "title"
var previous := "title"
var distance_index := 1
var neutral := false
var contact := true
var moving := true
var round_time := 0.0
var life := 100
var has_key := false
var powered := false
var dean: Figure
var exam: StaticBody3D
var exam_left := 0.0
var passed: Array[String] = []
var finals: Finals
var first_time := 0.0
var beast: Beast
var unlocked := false
var charges := CAPACITY.duplicate()
var slot := 0
var reload_left := 0.0
var cooldown := 0.0
var recoil := 0.0
var hurt := 0.0
var stunned_count := 0
var uses := 0
var step_phase := 0.0
var breath_delay := 0.0
var hit_time := 0.0
var message := ""
var message_time := 0.0
var hint := ""
var action := 0
var target: StaticBody3D
var pitch := 0.0

func _ready() -> void:
	add_child(dorm)
	routes = Routes.new(dorm)
	for child in dorm.get_children():
		if child.get_meta("kind", "") == "door":
			child.set_meta("origin", child.position)
			doors.append(child)
	add_child(player)
	player.collision_layer = 4
	player.collision_mask = 1
	player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	player.position = Vector3(0, 0, 6)
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.29
	capsule.height = 1.8
	collider.shape = capsule
	collider.position.y = 0.91
	player.add_child(collider)
	player.add_child(camera)
	camera.position.y = 1.62
	camera.near = 0.03
	camera.fov = 68
	camera.add_child(gear)
	camera.add_child(light)
	light.omni_range = 6
	light.light_energy = 0
	add_child(gallery)
	add_child(bounce)
	bounce.light_cull_mask = Figure.CAST_LAYER
	bounce.light_color = Color("ffe6d2")
	bounce.light_energy = 0.72
	bounce.light_specular = 0.32
	bounce.rotation_degrees = Vector3(-16, -32, 0)
	add_child(sound)
	add_child(crowd)
	for i in STARTS.size():
		_spawn(i, STARTS[i])
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.game = self
	hud.setup_menu()
	_show_model(0)
	_set_state(state)
	if OS.get_cmdline_user_args().has("--campus"):
		_enter_campus()
		_set_state("pause")

func _enter_campus() -> void:
	if finals:
		remove_child(finals)
		finals.queue_free()
	else:
		first_time = round_time
		doors.clear()
		routes = null
		remove_child(dorm)
		dorm.queue_free()
		for actor in actors:
			actor.collision_layer = 0
			actor.queue_free()
		actors.clear()
		dean = null
		exam = null
	bounce.visible = false
	finals = Finals.new()
	finals.damage.connect(_hurt)
	finals.cue.connect(sound.play)
	finals.notice.connect(_notify)
	finals.debris.connect(_debris)
	finals.won.connect(_finish.bind(true))
	add_child(finals)
	target = null
	hint = ""
	hurt = 0
	hit_time = 0
	round_time = 0
	life = 100
	unlocked = true
	charges = CAPACITY.duplicate()
	slot = 2
	reload_left = 0
	recoil = 0
	cooldown = 0
	player.position = Vector3(0,0,23)
	player.rotation = Vector3.ZERO
	pitch = 0.32
	camera.rotation.x = pitch
	_set_state("play")
	_notify("Poziom 2    /    Politechnika Gdańska    /    Punkt kontrolny")
	message_time = 3.4

func _spawn(index: int, start: Vector3) -> Figure:
	var actor := Figure.new(index)
	crowd.add_child(actor)
	actor.position = start
	actors.append(actor)
	actor.pose(0.0, player.position, false)
	return actor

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
	var title := state in ["title", "help"]
	var distance: float = 2.5 if title else [1.36, 3.2, 6.0][distance_index]
	gallery.position = Vector3(0, 1.56, 21 if finals else 6.3)
	gallery.fov = 51 if title else 45
	model.position = Vector3(0.72 if title else 0.0, 0, gallery.position.z - distance)
	var elevation := 1.05 if title else (model.height - 0.345 if distance_index == 0 else 0.92)
	gallery.look_at(Vector3(0, elevation, model.position.z))
	if title:
		model.turn = 0.0
	model.pose(0, gallery.position, not title and moving)
	model.compare(not title and neutral, title or contact)

func _set_state(next: String) -> void:
	state = next
	action = 0
	hud.sync_menu()
	var show_model := state in ["title", "help", "lab"]
	model.visible = show_model
	crowd.visible = not show_model
	gear.visible = not show_model
	light.visible = not show_model
	if show_model:
		gallery.make_current()
		_frame_model()
	else:
		camera.make_current()
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().has("--shots"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if state == "play" else Input.MOUSE_MODE_VISIBLE
	hud.queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == "play" and not OS.get_cmdline_user_args().has("--shots"):
		_set_state("pause")

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE or (event.keycode == KEY_TAB and state in ["title","play","pause","lab"]):
		get_viewport().set_input_as_handled()
		menu_action(event.keycode)

func menu_action(key: Key) -> void:
	if key == KEY_TAB:
		if state == "lab":
			_set_state(previous)
		else:
			previous = state
			_set_state("lab")
		return
	if state in ["help","lab"]:
		if key == KEY_ESCAPE:
			_set_state(previous if state == "lab" else "title")
		return
	if state == "play":
		if key == KEY_ESCAPE:
			_set_state("pause")
		return
	if state != "title":
		if key == KEY_X:
			get_tree().quit()
		elif key == KEY_M or (key == KEY_ESCAPE and state != "pause"):
			get_tree().change_scene_to_file("res://main.tscn")
		elif key in [KEY_ESCAPE,KEY_ENTER] and state == "pause":
			_set_state("play")
		elif key == KEY_ENTER:
			if state == "won":
				get_tree().reload_current_scene()
			elif finals:
				_enter_campus()
			else:
				var retry = load(scene_file_path).instantiate()
				retry.state = "play"
				get_tree().change_scene_to_node(retry)
		return
	match key:
		KEY_F: get_tree().change_scene_to_file("res://prologue.tscn")
		KEY_F1: _set_state("help")
		KEY_K: _set_state("play")

		KEY_ESCAPE: get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and state == "lab":
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_turn_model(event.relative.x * 0.01)
		return
	if event is InputEventMouseMotion and state == "play":
		player.rotate_y(-event.relative.x * 0.0025)
		pitch = clampf(pitch - event.relative.y * 0.0025, -1.32, 1.32)
		return
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if state == "play":
			action = MOUSE_BUTTON_LEFT
		return
	if not event is InputEventKey:
		return
	var key: int = event.keycode
	if state == "help" or (state == "title" and key != KEY_H):
		menu_action(key)
	elif key == KEY_H and (state == "title" or (state == "lab" and previous == "title")):
		Figure.hero = not Figure.hero
		for actor in actors:
			actor.load_visual()
			actor.pose(0, player.position, false)
		model.load_visual()
		_frame_model()
		hud.queue_redraw()

	elif state == "lab":
		match key:
			KEY_LEFT: _show_model(model.identity - 1)
			KEY_RIGHT: _show_model(model.identity + 1)
			KEY_1, KEY_2, KEY_3: distance_index = key - KEY_1
			KEY_L: neutral = not neutral
			KEY_C: contact = not contact
			KEY_SPACE: moving = not moving
		_frame_model()
		hud.queue_redraw()
	elif state != "play":
		menu_action(key)
	elif state == "play" and key in [KEY_E, KEY_F, KEY_R, KEY_1, KEY_2, KEY_3]:
		action = key

func _physics_process(delta: float) -> void:
	if state in ["title", "help"]:
		model.pose(delta, gallery.position, false)
		return
	if state == "lab":
		var spin := int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
		if spin:
			_turn_model(spin * PI * delta, delta)
		elif moving:
			model.pose(delta, gallery.position, true)
		return
	if state != "play":
		return
	round_time = minf(ROUND_TIME, round_time + delta)
	if round_time >= ROUND_TIME:
		_finish(false)
		return
	cooldown = maxf(0, cooldown - delta)
	hurt = maxf(0, hurt - delta)
	recoil = maxf(0, recoil - delta * 4.2)
	hit_time = maxf(0, hit_time - delta)
	message_time -= delta
	breath_delay -= delta
	if reload_left > 0:
		reload_left = maxf(0, reload_left - delta)
		if reload_left == 0:
			charges[slot] = CAPACITY[slot]
	_walk(delta)
	if exam:
		_advance_exam(delta)
	_aim()
	if action:
		_act(action)
		action = 0
	if state != "play":
		return
	if finals:
		finals.advance(delta, camera.global_position)
	else:
		for actor in actors:
			_chase(actor, delta)
			if state != "play":
				return
	if beast:
		beast.advance(delta, round_time)
	light.light_color = Color("53ffd9") if slot == 2 else Color.WHITE
	light.light_energy = recoil * recoil * (7.0 if slot == 2 else 3.0)
	gear.pose(slot, step_phase, recoil, 1.0 - reload_left / LOAD_TIME[slot] if reload_left > 0 else 0.0)
	hud.queue_redraw()

func _walk(delta: float) -> void:
	var direction := Vector3(int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)), 0, int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W)))
	player.velocity = player.basis * direction.normalized() * (5.1 if Input.is_key_pressed(KEY_SHIFT) else 3.35)
	player.move_and_slide()
	var speed := player.get_real_velocity().length()
	if speed > 0.1:
		var previous_step := floori(step_phase / PI)
		step_phase += speed * delta * 3.9
		if floori(step_phase / PI) != previous_step:
			sound.play("step")
	else:
		step_phase = 0
	camera.position.y = 1.62 + sin(2 * step_phase) * 0.013
	camera.rotation.x = pitch + recoil * 0.027

func _ray(to: Vector3, mask := 1, start := Vector3.INF) -> Dictionary:
	if start == Vector3.INF:
		start = camera.global_position
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start, to, mask))

func _aim() -> void:
	var hit := _ray(camera.global_position - camera.global_basis.z * 2.35)
	target = hit.get("collider")
	hint = ""
	if finals:
		hint = finals.prompt(target)
		return
	if target == null or not target.has_meta("kind"):
		for door in doors:
			var center: Vector3 = door.get_meta("origin")
			var offset := center - camera.global_position
			if door.get_meta("open", false) and offset.length() < 1.95 and -camera.global_basis.z.dot(offset.normalized()) > 0.45:
				target = door
				break
	if not target:
		return
	var title: String = target.get_meta("title", "")
	match target.get_meta("kind", ""):
		"door": hint = "E   Zamknij  " + title if target.get_meta("open", false) else "E   Otwórz  " + title + "      F   Wyważ"
		"power":
			hint = "Zasilanie włączone" if powered else ("E   Włącz zasilanie" if has_key else "Potrzebujesz klucza z 217")
		"hall":
			hint = "E   Otwórz salę" if powered else ("Włącz zasilanie w 218" if has_key else "Potrzebujesz klucza z 217")
		"exam":
			if title in passed:
				hint = "Egzamin %s zaliczony" % title
			elif target != exam:
				hint = ("E   Wznów egzamin " if target.has_meta("remaining") else "E   Rozpocznij egzamin ") + title
		"exit":
			if beast:
				hint = "Najpierw przełam pieczęcie bestii"
			else:
				hint = "E   Wyjdź na schody" if not dean else "Zalicz wszystkie egzaminy   %d / %d" % [passed.size(), EXAMS.size()]
		"locker": hint = "E   Weź klucz" if target.get_meta("open", false) else "E   Otwórz skrzynkę      F   Rozbij"
		"furniture": hint = "F   Rozbij   /   " + title

func _act(key: int) -> void:
	if key in [KEY_1, KEY_2] or (key == KEY_3 and unlocked):
		if slot != key - KEY_1:
			slot = key - KEY_1
			reload_left = 0
			cooldown = maxf(cooldown, 0.2)
	elif key == KEY_R:
		if reload_left == 0 and charges[slot] < CAPACITY[slot]:
			reload_left = LOAD_TIME[slot]
			sound.play("load")
	elif key == MOUSE_BUTTON_LEFT:
		_fire()
	elif target and cooldown <= 0:
		if finals:
			finals.interact(target, key)
			return
		var kind: String = target.get_meta("kind", "")
		if key == KEY_F and kind in ["door", "furniture", "locker"] and not target.get_meta("open", false):
			_break(target)
			cooldown = 0.25
		elif key == KEY_E:
			match kind:
				"door": _slide(target)
				"locker":
					if target.get_meta("open", false):
						_collect()
						_remove(target)
					else:
						target.set_meta("open", true)
						var front: Node3D = target.get_node("Front")
						create_tween().tween_property(front, "position:y", front.position.y + 0.86, 0.27)
						cooldown = 0.28
						sound.play("door")
				"power":
					if has_key and not powered:
						powered = true
						life = 100
						target.get_node("Done").visible = true
						sound.play("key")
						_notify("Prąd wrócił. Otwórz salę na końcu korytarza.")
				"hall":
					if powered and not dean:
						_remove(target)
						sound.play("door")
						dean = _spawn(Figure.DEAN, Vector3(0, 0, -23))
						life = 100
						_notify("Dziekan! Błysk zatrzyma go tylko na chwilę.")
				"exam":
					if dean and not exam and target.get_meta("title") not in passed:
						exam = target
						exam_left = exam.get_meta("remaining", EXAM_TIME)
						sound.play("load")
				"exit":
					if not dean and unlocked:
						_enter_campus()

func _advance_exam(delta: float) -> void:
	if camera.global_position.distance_squared_to(exam.global_position) > 2.8 * 2.8:
		exam.set_meta("remaining", exam_left)
		exam = null
		_notify("Egzamin wstrzymany. Wróć do terminala i naciśnij E.")
		return
	exam_left = maxf(0, exam_left - delta)
	if exam_left == 0:
		var title: String = exam.get_meta("title")
		passed.append(title)
		exam.get_node("Done").visible = true
		exam = null
		sound.play("key")
		if passed.size() < EXAMS.size():
			life = mini(100, life + 60)
			_notify("Egzamin %s zaliczony. Odzyskujesz siły. Dziekan przyspiesza!" % title)
		else:
			_transform_dean()

func _transform_dean() -> void:
	beast = Beast.new()
	dean.visual.add_child(beast)
	dean.position = Vector3(0,0,-21)
	dean.stun = 1.8
	dean.pose(0, player.position, false)
	unlocked = true
	_act(KEY_3)
	life = 100
	sound.play("near")
	_notify("Dziekan przemienia się! Otrzymujesz Supernową.")
	message_time = 3.2

func _nova() -> void:
	for actor in actors:
		var chest := actor.position + Vector3.UP * 1.35
		var line := chest - camera.global_position
		if line.length() < 18 and -camera.global_basis.z.dot(line.normalized()) > 0.84 and _ray(chest).is_empty():
			_freeze(actor, 3.8)
			if beast and actor == dean:
				beast.seals.pop_back().queue_free()
				sound.play("crack")
	if beast and beast.seals.is_empty():
		actors.erase(dean)
		dean.queue_free()
		beast = null
		dean = null
		sound.play("key")
		_notify("Pieczęcie pękły. Biegnij na schody!")


func _slide(door: StaticBody3D) -> void:
	var origin: Vector3 = door.get_meta("origin")
	var opening: bool = not door.get_meta("open", false)
	if not opening:
		for person in [player] + actors:
			if absf(origin.x - person.position.x) < 0.45 and absf(origin.z - person.position.z) < 1.04:
				_notify("Przejście jest zajęte")
				return
	door.set_meta("open", opening)
	door.collision_layer = 0 if opening else 1
	create_tween().tween_property(door, "position:z", origin.z + (1.38 if opening else 0.0), 0.24)
	cooldown = 0.27
	sound.play("door")

func _collect() -> void:
	has_key = true
	sound.play("key")
	_notify("Masz klucz. Włącz zasilanie w 218.")

func _remove(body: StaticBody3D) -> void:
	doors.erase(body)
	body.collision_layer = 0
	body.queue_free()
	if body == target:
		target = null
		hint = ""

func _break(body: StaticBody3D) -> void:
	sound.play("crack")
	if not body.get_meta("cracked", false):
		body.set_meta("cracked", true)
		_notify("Pęka. Jeszcze raz!")
		return
	if body.get_meta("kind") == "locker":
		_collect()
	_debris(body.position)
	_remove(body)

func _debris(at: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var shards := GPUParticles3D.new()
	var material := ParticleProcessMaterial.new()
	material.direction = Vector3.UP
	material.spread = 85
	material.initial_velocity_min = 1.6
	material.initial_velocity_max = 3.8
	material.color = Color("c29561")
	shards.process_material = material
	shards.draw_pass_1 = BoxMesh.new()
	shards.draw_pass_1.size = Vector3(0.12, 0.045, 0.06)
	var chip := StandardMaterial3D.new()
	chip.vertex_color_use_as_albedo = true
	shards.draw_pass_1.material = chip
	shards.amount = 25
	shards.position = at
	shards.lifetime = 0.68
	shards.one_shot = true
	shards.explosiveness = 1.0
	shards.finished.connect(shards.queue_free)
	add_child(shards)
	shards.emitting = true

func _fire() -> void:
	if reload_left > 0 or cooldown > 0:
		return
	if charges[slot] == 0:
		_notify("R   Przeładuj")
		return
	charges[slot] -= 1
	uses += 1
	recoil = 1.0
	cooldown = 0.39 if slot == 0 else 0.85
	sound.play("flash" if slot == 0 else "slide")
	if finals:
		var range_m: float = [14.0, 6.5, 18.0][slot]
		var object = _ray(camera.global_position - camera.global_basis.z * range_m, 3).get("collider")
		if finals.impact(object):
			hit_time = 0.23
		if slot == 1:
			_project_court()
	elif slot == 2:
		_nova()
	elif slot == 0:
		var hit := _ray(camera.global_position - camera.global_basis.z * 14, 3)
		if hit.get("collider") is Figure:
			_freeze(hit.collider, 3.3)
	else:
		for actor in actors:
			var chest := actor.position + Vector3.UP * 1.23
			var direction := chest - camera.global_position
			if direction.length() < 6.5 and -camera.global_basis.z.dot(direction.normalized()) > 0.68 and _ray(chest).is_empty():
				_freeze(actor, 4.8)
		_notify("Błysk projektora")

func _project_court() -> void:
	for panel in finals.court.panels:
		if not is_instance_valid(panel) or panel.is_queued_for_deletion():
			continue
		var offset := panel.global_position - camera.global_position
		if offset.length() <= 6.5 and -camera.global_basis.z.dot(offset.normalized()) > 0.68 and _ray(panel.global_position).get("collider") == panel:
			finals.impact(panel)

func _freeze(actor: Figure, duration: float) -> void:
	if actor.stun <= 0:
		stunned_count += 1
	actor.stun = duration * 0.25 if actor == dean else duration
	hit_time = 0.23

func _awake(identity: int) -> bool:
	match identity:
		Figure.PORTER: return round_time > 2
		Figure.CLEANER: return has_key
		Figure.REGULAR, Figure.STUDENT: return powered
		_: return true

func _chase(actor: Figure, delta: float) -> void:
	actor.stun = maxf(0, actor.stun - delta)
	actor.attack_delay -= delta
	var offset := player.position - actor.position
	var distance := offset.length()
	var active := actor.stun <= 0 and _awake(actor.identity)
	var walking := false
	if active:
		var eyes := actor.position + Vector3.UP * 1.15
		if distance < 3.2 and breath_delay <= 0:
			sound.play("near")
			breath_delay = 3.6
		if distance < 0.94 and _ray(eyes + offset, 1, eyes).is_empty():
			_hurt()
		else:
			if not actor.has_meta("goal") or Engine.get_physics_frames() % 9 == actor.identity or actor.position.distance_to(actor.get_meta("goal")) < 0.12:
				actor.set_meta("goal", routes.towards(actor.position, player.position))
			var goal: Vector3 = actor.get_meta("goal")
			var direction := (goal - actor.position).normalized()
			for other in actors:
				if other != actor:
					var apart := actor.position - other.position
					direction += apart.normalized() * maxf(0, 0.74 - apart.length()) * 1.75
			var speed: float = Figure.CAST[actor.identity].speed
			if actor == dean:
				speed += 0.3 * passed.size()
			actor.velocity = direction.limit_length() * speed
			actor.move_and_slide()
			walking = actor.get_real_velocity().length() > 0.1
			var collision := actor.get_last_slide_collision()
			if collision and actor.attack_delay <= 0:
				var object := collision.get_collider()
				if object.get_meta("kind", "") in ["door", "furniture"] and not object.is_queued_for_deletion():
					_break(object)
					actor.attack_delay = 1.4
	actor.pose(delta, player.position, walking)

func _hurt() -> void:
	if hurt > 0:
		return
	life = maxi(0, life - 20)
	hurt = 1.1
	sound.play("hurt")
	if life == 0:
		_finish(false)

func _notify(text: String) -> void:
	message = text
	message_time = 1.25

func _finish(won: bool) -> void:
	_set_state("won" if won else "lost")
	sound.play("win" if won else "loss")
