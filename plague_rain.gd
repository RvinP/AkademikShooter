extends RefCounted

var _points: Array[Vector2]
var _first: float
var _interval: float
var _layers: Array[ShaderMaterial] = []

func _init(points: Array[Vector2], first: float, interval: float) -> void:
	_points = points
	_first = first
	_interval = interval

func shower(parent: Node3D, mesh: Mesh, pieces: int, shader: Shader) -> ShaderMaterial:
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.use_custom_data = true
	field.mesh = mesh
	field.instance_count = _points.size()*pieces
	for i in _points.size():
		var origin := Vector3(_points[i].x,0,_points[i].y)
		for j in pieces:
			var index := i*pieces+j
			field.set_instance_transform(index,Transform3D(Basis.IDENTITY,origin))
			field.set_instance_custom_data(index,Color(_first+i*_interval,j,i))
	field.custom_aabb = AABB(Vector3(-20,-2,-50),Vector3(40,40,60))
	var layer := ShaderMaterial.new()
	layer.shader = shader
	_layers.append(layer)
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = field
	batch.material_override = layer
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(batch)
	return layer

func strike(game, before: float, age: float, feet: Vector3, crater: float, reach: float, until := 0.0) -> bool:
	for layer in _layers:
		layer.set_shader_parameter("age",age)
	var player := Vector2(feet.x,feet.z)
	var hit := false
	for i in _points.size():
		var time := _first+i*_interval
		if age < time:
			break
		var point := _points[i]
		if before < time:
			game.scar(Vector3(point.x,0,point.y),crater)
		elif age >= until:
			continue
		if point.distance_squared_to(player) <= reach*reach:
			hit = true
	return hit
