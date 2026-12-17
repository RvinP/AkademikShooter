extends "res://runner.gd"

const Controls = preload("res://bindings.gd")
const Contact = preload("res://first_contact.gd")
const OPEN := Contact.END
var contact: Contact
const SILENCE := 20.0
const WATCHERS := 7
const CHECKPOINTS := [250,455,735,1000,1270,1550,1810,2060,2280]
@export var underground := false
var checkpoint := 0
var saved: Dictionary
var kit
var threats
const Trail = preload("res://pilgrimage.gd")
const Forest = preload("res://primeval.gd")
const Elders = preload("res://forest_elders.gd")
var elders := Elders.new()
var echoes := preload("res://trail_echo.gd").new()
var choir := preload("res://choir.gd").new(Vector3(-24,3.7,-1416))
var forest: Forest
const Watcher = preload("res://watcher.gd")
const Run = preload("res://watcher_run.gd")
const Pod = preload("res://chronopod.gd")
var pod: Pod
var outside := -1.0
var watchers: Array[Watcher] = []
var _runs: Dictionary[Watcher,Run] = {}
var hunting := false
var _ambush := 0.0
var _next_z := INF
var _call := 0.0

func _ready() -> void:
	forest = preload("res://underforest.gd").new() if underground else Forest.new()
	add_child(forest)
	var bounds := StaticBody3D.new()
	forest.add_child(bounds)
	var width := 2.0 * (Trail.BORDER + 1)
	var length := float(Trail.SOUTH-Trail.NORTH+2)
	var center := (Trail.NORTH+Trail.SOUTH)*0.5
	_box(bounds,Vector3(0,-0.25,center),Vector3(width,0.5,length))
	for side in [-Trail.BORDER-0.5,Trail.BORDER+0.5]:
		_box(bounds,Vector3(side,4,center),Vector3(1,8,length))
	for end in [Trail.NORTH-0.5,Trail.SOUTH+0.5]:
		_box(bounds,Vector3(0,4,end),Vector3(width,8,1))
	add_child(elders)
	add_child(echoes)
	add_child(choir)
	if underground:
		elders.hide()
		echoes.gods.hide()
		echoes.sky.hide()
	else:
		pod = Pod.new()
		pod.position.z = 5
		forest.add_child(pod)
	add_child(sound)
	sound.forest()
	kit = preload("res://trail_kit.gd").new()
	threats = preload("res://trail_threats.gd").new()
	threats.slain = saved.get("slain",0)
	add_child(threats)
	add_child(kit)
	kit.setup(self)
	if underground or not saved.is_empty():
		elapsed = OPEN
		outside = 0
		if pod:
			pod.advance(OPEN)
		var z := 5 if underground and not checkpoint else -checkpoint
		_spawn(Vector3(Trail.road(z),0,z))
		forest.follow(player.position)
	else:
		_spawn(pod.position)
		contact = Contact.new()
		add_child(contact)
		contact.hide()
	if not saved.is_empty():
		kit.restore(self,saved)
	camera.far = 860
	hud = preload("res://prologue_hud.gd").new()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	_set_state("play")
	if outside < 0:
		_wake(0)
	_warm_trail()

func _warm_trail() -> void:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() != "gl_compatibility":
		return
	var lake := Trail.LAKES[0]
	var shore := Vector3(Trail.road(lake.z),1.62,lake.z+40)
	var village := Trail.TOWNS[0]+Vector3(0,1.62,43)
	var gate := Trail.Mouth.EXIT+Vector3(0,1.62,65)
	for place: Vector3 in [shore,village,gate]:
		var view := SubViewport.new()
		view.size = Vector2i(64,64)
		view.msaa_3d = get_viewport().msaa_3d
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(view)
		var lens := Camera3D.new()
		view.add_child(lens)
		lens.position = place
		lens.fov = 90
		lens.far = camera.far
		if place == shore:
			var lurker := Watcher.new(0)
			view.add_child(lurker)
			lurker.position = shore + Vector3(-2,-1.62,-6)
		RenderingServer.frame_post_draw.connect(view.queue_free,CONNECT_ONE_SHOT)

func _box(body: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.position = at
	collider.shape = shape
	body.add_child(collider)

func _enter_cave() -> void:
	var next = load("res://waves.tscn" if underground else "res://descent.tscn").instantiate()
	next.saved = kit.save_loadout(self)
	_continue_to(next)

func _restart() -> void:
	var next = load(scene_file_path).instantiate()
	next.checkpoint = checkpoint
	next.saved = kit.save_loadout(self)
	next.saved.slain = threats.slain
	_continue_to(next)

func menu_action(key: Key) -> void:
	if state == "pause" and key == KEY_ENTER:
		_enter_cave()
	else:
		super(key)

func _unhandled_input(event: InputEvent) -> void:
	if state != "play":
		super(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if contact and event.keycode == KEY_SPACE:
			_leave_pod()
			return
		if testing and event.keycode == KEY_I:
			immortal = not immortal
			_notice("Nieśmiertelność: " + ("wł." if immortal else "wył."))
		elif outside >= 0 and event.keycode == KEY_E:
			echoes.respond(self)
	if not contact:
		super(event)
		kit.handle_input(event,self)

func _physics_process(delta: float) -> void:
	if state != "play":
		return
	var last := elapsed
	elapsed += delta
	if contact:
		if elapsed >= OPEN:
			_leave_pod()
		elif elapsed < Contact.STEP:
			_wake(last)
		else:
			contact.show()
			contact.advance(last,self)
		forest.follow(player.position)
		hud.queue_redraw()
		return
	_move(delta)
	forest.follow(player.position)
	if Forest.Mouth.THRESHOLD.has_point(player.position):
		_enter_cave()
		return
	outside += delta
	echoes.advance(delta,self)
	hurt = maxf(0,hurt-delta)
	for mark: int in CHECKPOINTS:
		if -player.position.z < mark:
			break
		if checkpoint < mark:
			checkpoint = mark
			_notice("Punkt kontrolny   /   %d m" % mark)
	kit.advance(delta,self)
	threats.advance(delta,self)
	if state == "play":
		echoes.camps.combat(delta,self)
	if state == "play" and outside >= SILENCE:
		sound.trail(delta,player.position,-1 if underground else threats.slain)
		_run_watchers(delta)
	hud.queue_redraw()

func _leave_pod() -> void:
	contact.queue_free()
	contact = null
	camera.environment = null
	hud.tape.set_shader_parameter("trance",0.0)
	elapsed = OPEN
	outside = 0
	pod.advance(OPEN)
	player.position = Contact.EXIT
	camera.position = Vector3.UP*1.62
	camera.rotation = Vector3.ZERO
	camera.fov = 77

func _wake(last: float) -> void:
	pod.advance(minf(elapsed,OPEN))
	var sit := smoothstep(0.55,3.8,elapsed)
	camera.position.y = lerpf(1.05,1.62,sit)
	camera.rotation = Vector3(-0.49 + 0.49*sit + 0.06*sin(sit*PI),0,-0.11*(1.0-sit))
	camera.fov = 63 + 14*sit
	if last < 1.45 and elapsed >= 1.45:
		sound.play("load")
	if last < 2.0 and elapsed >= 2.0:
		sound.play("slide")
	if last < 4.4 and elapsed >= 4.4:
		sound.play("door")

func collect_targets(shot) -> void:
	for body in watchers:
		if not body.visible or _runs[body].health <= 0:
			continue
		var hit := _hit_watcher.bind(body)
		var chest := body.position + body.basis.z*0.14
		shot.offer(chest + Vector3.UP*1.07,0.51,hit)
		shot.offer(chest + Vector3.UP*1.6,0.31,hit)
		shot.offer(body.position + Vector3.UP*0.48,0.35,hit)
	threats.offer(shot)
	echoes.camps.offer(shot)

func _hit_watcher(_tool: int, damage: int, body: Watcher) -> void:
	var runner := _runs[body]
	runner.health -= damage
	if runner.health <= 0:
		body.fallen = 0.001
		body.strike = 0
		body.throw_phase = -1
		sound.echo("impact",body.position)
	_alert()

func _alert() -> void:
	if hunting:
		return
	hunting = true
	_call = outside
	for runner: Run in _runs.values():
		runner.alert()
	warn("Łowcy atakują!")

func warn(label: String) -> void:
	_notice(label+"   /   "+Controls.label(KEY_Q)+"   Unik")

func _ambush_clear(center: Vector3) -> bool:
	for body in watchers:
		if body.position.distance_squared_to(center) < 70*70:
			return false
	return true

func _start_ambush(center: Vector3, space: PhysicsDirectSpaceState3D) -> void:
	for body in watchers:
		body.queue_free()
	watchers.clear()
	_runs.clear()
	var trees := forest.trunks_near(center)
	for index in WATCHERS:
		var runner := Run.new(index)
		var body := Watcher.new(index)
		if not runner.conceal(body,trees,center,-player.basis.z,watchers,space):
			body.free()
			break
		body.hide()
		add_child(body)
		watchers.append(body)
		_runs[body] = runner
	_ambush = outside
	_call = outside
	_next_z = center.z - (30 if watchers.is_empty() else 280)
	hunting = false

func _run_watchers(delta: float) -> void:
	var center := Vector3(player.position.x,0,player.position.z)
	var velocity := Vector3(player.velocity.x,0,player.velocity.z)
	var space := get_world_3d().direct_space_state
	if center.z <= _next_z and _ambush_clear(center):
		_start_ambush(center,space)
		return
	var time := outside - _ambush
	if time >= 10 and not watchers.is_empty():
		_alert()
	var trees: PackedVector4Array
	for i in watchers.size():
		if not hunting and time < 0.42*i:
			break
		var body := watchers[i]
		var runner := _runs[body]
		if runner.health <= 0:
			if body.fallen < 1:
				body.fallen = minf(1,body.fallen+delta/0.7)
				body.pose(time,0,camera.global_position)
			continue
		if body.position.distance_squared_to(center) > 100*100:
			body.hide()
			continue
		if not body.visible:
			if runner.hidden_from.distance_squared_to(center) > 0.25:
				if trees.is_empty():
					trees = forest.trunks_near(center)
				if not runner.conceal(body,trees,center,-player.basis.z,watchers,space):
					continue
			sound.watcher(body.position,false)
		if outside >= _call:
			sound.watcher(body.position + Vector3.UP*1.6,true)
			_call = outside + 4.7
		runner.advance(body,delta,time,center,velocity,self,space)
		if state != "play":
			break
