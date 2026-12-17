extends "res://runner.gd"

const OPEN := 5.0
const SILENCE := 20.0
const WATCHERS := 7
const EXTENT := 80.0
const Forest = preload("res://primeval.gd")
const Elders = preload("res://forest_elders.gd")
var elders := Elders.new()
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
	var width := 2.0 * (EXTENT + 1.0)
	_box(bounds,Vector3(0,-0.25,0),Vector3(width,0.5,width))
	for side in [-EXTENT-0.5,EXTENT+0.5]:
		_box(bounds,Vector3(side,4,0),Vector3(1,8,width))
		_box(bounds,Vector3(0,4,side),Vector3(width,8,1))
	for foot: Vector3 in Elders.POSITIONS:
		_box(bounds,foot + Vector3.UP*3,Vector3(5*Elders.SCALE,6,5*Elders.SCALE))
	add_child(elders)
	pod.position.z = 5
	forest.add_child(pod)

	add_child(sound)
	sound.forest()
	gear = Node3D.new()
	_spawn(pod.position)
	hud = preload("res://prologue_hud.gd").new()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	_set_state("play")
	_wake(0)

func _box(body: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.position = at
	collider.shape = shape
	body.add_child(collider)

func menu_action(key: Key) -> void:
	if state == "pause" and key == KEY_ENTER:
		get_tree().change_scene_to_file("res://waves.tscn")
	else:
		super(key)

func _unhandled_input(event: InputEvent) -> void:
	if state == "play" and outside >= SILENCE + 5.0 and event is InputEventKey and event.physical_keycode == KEY_E and event.pressed and not event.echo:
		get_tree().change_scene_to_file("res://waves.tscn")
	elif state != "play" or elapsed >= OPEN:
		super(event)

func _physics_process(delta: float) -> void:
	if state != "play":
		return
	var last := elapsed
	elapsed += delta
	elders.pose(elapsed,camera.global_position)
	if last < OPEN:
		_wake(last)
	else:
		_move(delta)
		if outside >= 0:
			outside += delta
		elif player.position.z < pod.position.z - 1.4:
			outside = 0
		if outside >= SILENCE:
			if watchers.is_empty():
				_arrive()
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
	for tree in forest.trunks:
		var ray := Vector3(tree.x,0,tree.z) - center
		var distance := ray.length()
		if distance < 3.2 or distance > 29 or maxf(absf(tree.x),absf(tree.z)) > EXTENT - 2.0:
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
