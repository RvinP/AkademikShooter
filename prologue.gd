extends "res://runner.gd"

const OPEN := 5.0
const SILENCE := 20.0
const WATCHERS := 7
const EXTENT := 80.0
const Paths = preload("res://swarm_routes.gd")
const Elders = preload("res://forest_elders.gd")
var elders := Elders.new()
var paths: Paths
const Watcher = preload("res://watcher.gd")
var pod := preload("res://chronopod.gd").new()
var outside := -1.0
var watchers: Array[CharacterBody3D] = []
var _footfall := 0.0
var _call := 0.0
var _step := 0

func _ready() -> void:
	var forest := preload("res://primeval.gd").new()
	add_child(forest)
	var bounds := StaticBody3D.new()
	forest.add_child(bounds)
	var width := 2.0 * (EXTENT + 1.0)
	_box(bounds,Vector3(0,-0.25,0),Vector3(width,0.5,width))
	for side in [-EXTENT-0.5,EXTENT+0.5]:
		_box(bounds,Vector3(side,4,0),Vector3(1,8,width))
		_box(bounds,Vector3(0,4,side),Vector3(width,8,1))
	for foot: Vector3 in Elders.POSITIONS:
		_box(bounds,foot + Vector3.UP*3,Vector3(5,6,5))
	add_child(elders)
	pod.position.z = 5
	forest.add_child(pod)
	paths = Paths.new(forest,Rect2(-width/2,-width/2,width,width))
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
			_surround(delta)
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

func _center() -> Vector3:
	return player.position * Vector3(1,0,1)

func _entry(angle: float) -> Vector3:
	var center := _center()
	for step in 40:
		var ray := Vector3(sin(angle),0,-cos(angle))
		var point := center + ray*(13.5+step%4*1.5)
		var cell := paths.cell(point)
		if paths.distance[cell] > 0 and paths.points[cell].distance_squared_to(point) < 0.4:
			var clear := true
			for other in watchers:
				if other.position.distance_squared_to(paths.points[cell]) < 1.0:
					clear = false
					break
			if clear:
				return paths.points[cell]
		angle += 0.17
	return paths.points[paths.distance.find(18)]

func _arrive() -> void:
	paths.chase(_center())
	var shape := CapsuleShape3D.new()
	shape.radius = 0.31
	shape.height = 1.79
	for i in WATCHERS:
		var runner := CharacterBody3D.new()
		runner.collision_layer = 0
		runner.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		var angle := TAU*i/WATCHERS
		runner.position = _entry(angle)
		runner.add_child(Watcher.new(i))
		var collider := CollisionShape3D.new()
		collider.position.y = 0.94
		collider.shape = shape
		runner.add_child(collider)
		add_child(runner)
		watchers.append(runner)

func _surround(delta: float) -> void:
	var time := outside - SILENCE
	var center := _center()
	paths.chase(center)
	var fastest := 0.0
	var source := Vector3.ZERO
	for i in WATCHERS:
		var body := watchers[i]
		var angle := TAU*i/WATCHERS + sin(time*0.52+i)*0.18
		var goal := center + Vector3(sin(angle),0,-cos(angle))*(1.85 + i%3*0.52)
		var offset := goal - body.position
		var pace := (7.2 - i%3*0.6)*smoothstep(0.15*i,0.15*i+0.47,time)
		if body.test_move(body.global_transform,offset):
			var next := body.position if body.position.distance_squared_to(center) < 3.2 else paths.towards(body.position,center)
			body.velocity = ((next-body.position)/delta).limit_length(pace)
		else:
			body.velocity = (offset*3.1).limit_length(pace)
		body.move_and_slide()
		var speed := body.get_real_velocity().length()
		var gaze := player.position - body.position
		var heading := gaze.lerp(body.velocity,smoothstep(0.5,3.0,speed))
		body.rotation.y = lerp_angle(body.rotation.y,atan2(heading.x,heading.z),1.0 if time < 0.1 else minf(1,delta*9))
		body.get_child(0).pose(time,speed,camera.global_position)
		if speed > fastest:
			fastest = speed
			source = body.position
	_footfall -= delta
	_call -= delta
	if _call <= 0:
		sound.watcher(watchers[_step%WATCHERS].position + Vector3.UP*1.6,true)
		_call = 4.7
		_step += 2
	if fastest > 1.0 and _footfall <= 0:
		sound.watcher(source,false)
		_footfall = 0.65/fastest
