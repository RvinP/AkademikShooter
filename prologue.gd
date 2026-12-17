extends "res://runner.gd"

const OPEN := 5.0
const SILENCE := 20.0
const WATCHERS := 7
const Trail = preload("res://pilgrimage.gd")
const Forest = preload("res://primeval.gd")
const Elders = preload("res://forest_elders.gd")
var elders := Elders.new()
var choir := preload("res://choir.gd").new(Vector3(-24,3.7,-1416))
var forest := Forest.new()
const Watcher = preload("res://watcher.gd")
var pod := preload("res://chronopod.gd").new()
var outside := -1.0
var watchers: Array[Watcher] = []
var _cover := PackedVector3Array()
var _steps := PackedVector3Array()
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
	add_child(elders)
	add_child(choir)
	pod.position.z = 5
	forest.add_child(pod)

	add_child(sound)
	sound.forest()
	gear = Node3D.new()
	_spawn(pod.position)
	camera.far = 150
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
	if state != "play" or elapsed >= OPEN:
		super(event)

func _physics_process(delta: float) -> void:
	if state != "play":
		return
	var last := elapsed
	elapsed += delta
	elders.pose(elapsed,camera.global_position)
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
			choir.pose(outside,camera.global_position)
			if watchers.is_empty():
				_arrive()
			if not watchers.is_empty() and player.position.distance_squared_to(_cover[0]) < 6400:
				_reveal()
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

func _arrive() -> void:
	var center := player.position * Vector3(1,0,1)
	var forward := -player.global_basis.z
	var space := get_world_3d().direct_space_state
	var sight := PhysicsRayQueryParameters3D.create(camera.global_position,center,1)
	var sites: Array[Vector4] = []
	for tree in forest.trunks_near(center):
		var ray := Vector3(tree.x,0,tree.z) - center
		var distance := ray.length()
		if distance < 3.2 or distance > 47 or absf(tree.x) > Trail.BORDER-2 or tree.z > Trail.SOUTH-2 or tree.z < Trail.NORTH+2:
			continue
		var rank := absf(distance-6.0) - 5.0*forward.dot(ray)/distance + 12.0*maxf(0,0.52-tree.w)
		tree.y = rank
		sites.append(tree)
	sites.sort_custom(func(a: Vector4,b: Vector4): return a.y < b.y)
	for tree in sites:
		var trunk := Vector3(tree.x,0,tree.z)
		var ray := center.direction_to(trunk)
		var depth := 1.21*tree.w + 0.48
		var hidden := trunk + ray*depth
		var slide := ray.cross(Vector3.UP) * (tree.w * (1.0 + depth/center.distance_to(trunk)) + 0.32)
		if slide.dot(forward) < 0:
			slide = -slide
		sight.to = hidden + slide + Vector3.UP*1.6
		if not space.intersect_ray(sight).is_empty():
			slide = -slide
			sight.to = hidden + slide + Vector3.UP*1.6
			if not space.intersect_ray(sight).is_empty():
				continue
		var watcher := Watcher.new(watchers.size())
		watcher.position = hidden
		watcher.hide()
		add_child(watcher)
		watchers.append(watcher)
		_cover.append(hidden)
		_steps.append(slide)
		if watchers.size() == WATCHERS:
			break

func _reveal() -> void:
	var time := outside - SILENCE
	for i in watchers.size():
		var delay := time - 0.42*i
		if delay < 0:
			break
		var body := watchers[i]
		if not body.visible:
			body.show()
			sound.watcher(body.position,false)
		var amount := smoothstep(0.0,1.95,delay)
		body.position = _cover[i] + _steps[i]*amount
		var toward := camera.global_position - body.position
		body.rotation.y = atan2(toward.x,toward.z)
		body.pose(time,0.86*sin(amount*PI),camera.global_position)
	if time >= _call and not watchers.is_empty():
		sound.watcher(watchers[_step % watchers.size()].position + Vector3.UP*1.6,true)
		_step += 2
		_call += 4.7
