extends "res://runner.gd"

const OPEN := 5.0
const SILENCE := 20.0
const WATCHERS := 7
const Trail = preload("res://pilgrimage.gd")
const Forest = preload("res://primeval.gd")
const Elders = preload("res://forest_elders.gd")
var elders := Elders.new()
var echoes := preload("res://trail_echo.gd").new()
var choir := preload("res://choir.gd").new(Vector3(-24,3.7,-1416))
var forest := Forest.new()
const Watcher = preload("res://watcher.gd")
const Run = preload("res://watcher_run.gd")
var pod := preload("res://chronopod.gd").new()
var outside := -1.0
var watchers: Array[Watcher] = []
var _runs: Dictionary[Watcher,Run] = {}
var _call := 0.0
var _step := 0

func _ready() -> void:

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
	for foot: Vector3 in Elders.POSITIONS:
		var footprint := Vector3(5*Elders.SCALE,6,5*Elders.SCALE)
		if foot.z < -100:
			footprint = Vector3(12,6,19) if foot.x < 0 else Vector3(22,6,29)
		_box(bounds,foot + Vector3.UP*3,footprint)
	for foot: Vector3 in echoes.Gods.POSITIONS:
		_box(bounds,foot + Vector3.UP*3,Vector3(16,6,16))
	add_child(elders)
	add_child(echoes)
	add_child(choir)
	pod.position.z = 5
	forest.add_child(pod)

	add_child(sound)
	sound.forest()
	gear = Node3D.new()
	_spawn(pod.position)
	camera.far = 860
	hud = preload("res://prologue_hud.gd").new()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	_set_state("play")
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
	_continue_to(load("res://waves.tscn").instantiate())

func menu_action(key: Key) -> void:
	if state == "pause" and key == KEY_ENTER:
		_enter_cave()
	else:
		super(key)

func _unhandled_input(event: InputEvent) -> void:
	if state == "play" and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		echoes.respond(self)
	elif state != "play" or elapsed >= OPEN:
		super(event)

func _physics_process(delta: float) -> void:
	if state != "play":
		return
	var last := elapsed
	elapsed += delta
	if last < OPEN:
		_wake(last)
		forest.follow(player.position)
	else:
		_move(delta)
		forest.follow(player.position)
		if Forest.Mouth.THRESHOLD.has_point(player.position):
			_enter_cave()
			return
		if outside >= 0:
			outside += delta
		elif player.position.z < pod.position.z - 1.4:
			outside = 0
		if outside >= SILENCE:
			sound.trail(delta,player.position)
			_run_watchers(delta)
	echoes.advance(delta,self)
	hud.queue_redraw()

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

func _run_watchers(delta: float) -> void:
	var center := Vector3(player.position.x,0,player.position.z)
	var velocity := Vector3(player.velocity.x,0,player.velocity.z)
	var space := get_world_3d().direct_space_state
	var trees: PackedVector4Array
	if watchers.size() < WATCHERS:
		trees = forest.trunks_near(center)
		for index in range(watchers.size(),WATCHERS):
			var runner := Run.new(index)
			var body := Watcher.new(index)
			if not runner.conceal(body,trees,center,-player.basis.z,watchers,space):
				body.free()
				break
			body.hide()
			add_child(body)
			watchers.append(body)
			_runs[body] = runner
		return
	var time := outside - SILENCE
	for i in WATCHERS:
		if time < 0.42*i:
			break
		var body := watchers[i]
		var runner := _runs[body]
		var distant := body.position.distance_squared_to(center) > 10000 and not camera.is_position_in_frustum(body.position + Vector3.UP)
		if distant:
			body.hide()
		if not body.visible:
			if distant or runner.hidden_from.distance_squared_to(center) > 0.25:
				if trees.is_empty():
					trees = forest.trunks_near(center)
				if not runner.conceal(body,trees,center,-player.basis.z,watchers,space):
					continue
			sound.watcher(body.position,false)
		runner.advance(body,delta,time,center,velocity,camera.global_position,watchers,space)
	if time >= _call:
		sound.watcher(watchers[_step % WATCHERS].position + Vector3.UP*1.6,true)
		_step += 2
		_call += 4.7
