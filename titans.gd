extends "res://runner.gd"

const Field = preload("res://titan_field.gd")
const Gear = preload("res://titan_gear.gd")
const Routes = preload("res://swarm_routes.gd")
const Colossi = preload("res://colossi.gd")
const Flood = preload("res://deluge.gd")
const FLIGHT := 2.5
const SHOTS := ["marksman","heavy","flash"]
const NO_TARGETS: Array[Vector3] = []
var previous_time := 0.0
var previous_score := 0
var giants := Colossi.new()
var waypoint := Colossi.BOOTS
var cooldown := 0.0
var field := Field.new()
var flood: Flood

func _ready() -> void:
	add_child(field)
	add_child(sound)
	sound.start_siege(false,true)
	gear = Gear.new()
	gear.hide()
	_spawn(Field.START)
	add_child(giants)
	giants.setup(Routes.new(field,Field.BOUNDS))
	giants.damage.connect(_hurt)
	giants.stomp.connect(sound.play.bind("stomp"))
	hud = preload("res://titan_hud.gd").new()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	_set_state("choose")
	hud.choose()

func _unhandled_input(event: InputEvent) -> void:
	if state == "choose" and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_1,KEY_2,KEY_3]:
			menu_action(event.keycode)
			return
	super(event)

func menu_action(key: Key) -> void:
	if state != "choose" or key not in [KEY_1,KEY_2,KEY_3]:
		super(key)
		return
	slot = key - KEY_1
	hud.menu.hide()
	gear.show()
	gear.hold(slot,0,0,0)
	sound.play("roar")
	_set_state("play")

func _restart() -> void:
	if state == "won":
		get_tree().change_scene_to_file("res://prologue.tscn")
		return
	var next = load(scene_file_path).instantiate()
	next.previous_score = previous_score
	next.previous_time = previous_time
	get_tree().change_scene_to_node(next)

func _physics_process(delta: float) -> void:
	if state == "won":
		flood.advance(delta)
		if not hud.actions.visible and flood.time >= flood.RESULT:
			hud.actions.show()
			hud.actions.get_child(0).grab_focus()
		hud.queue_redraw()
		return
	if state != "play":
		return
	_move(delta)
	elapsed += delta
	hurt = maxf(0,hurt-delta)
	hit_time = maxf(0,hit_time-delta)
	message_time -= delta
	cooldown = maxf(0,cooldown-delta)
	swing = maxf(0,swing-delta/minf(0.26,Gear.INTERVALS[slot]))
	var boots := giants.boots
	var bosses := giants.bosses
	giants.advance(delta,player.position)
	if state != "play":
		return
	if giants.boots and not boots:
		jump_speed = 23.5
		sound.play("key")
		_notice("Przytrzymaj Spację i strzelaj w rdzenie w locie")
	if giants.bosses and not bosses:
		life = mini(100,life+35)
		sound.play("roar")
		_notice("Dwaj władcy stoczni   /   Celuj wysoko!")
	if cooldown == 0 and (attacking or click_slot >= 0):
		_fire()
	click_slot = -1
	gear.hold(slot,step_phase,swing,elapsed)
	if giants.bosses and giants.remaining == 0:
		_set_state("won")
		gear.hide()
		giants.hide()
		flood = Flood.new()
		add_child(flood)
		flood.start(camera,sound,field)
		hud.overlay(flood.lens)
		return
	if giants.boots:
		waypoint = nearest()
	hud.queue_redraw()

func nearest() -> Vector3:
	var best := INF
	var point := Vector3.INF
	for core in giants.targets():
		var distance := camera.global_position.distance_squared_to(core)
		if distance < best:
			point = core
			best = distance
	return point

func airborne() -> bool:
	return giants.boots and player.position.y >= FLIGHT

func _fire() -> void:
	cooldown = Gear.INTERVALS[slot]
	swing = 1.0
	sound.play(SHOTS[slot])
	var targets := giants.targets() if airborne() else NO_TARGETS
	var hits: Dictionary = gear.fire(slot,camera.global_position,-camera.global_basis.z,targets,giants.radius)
	if hits.is_empty():
		return
	sound.play("stomp" if slot == 1 else "impact")
	hit_time = 0.14
	for index in hits:
		giants.wound(index,hits[index])
