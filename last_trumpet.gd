extends Node3D

const Herald = preload("res://trumpet_herald.gd")
const Paving = preload("res://plaza_paving.gd")
const DISTANCE := 5.25 * Paving.MAP_SCALE
const EYE := Vector3(1, 1.62, -2)
const THRONE := EYE + (Vector3(-10.5, 15.9, -23.7) - EYE) * DISTANCE

var _angel := Node3D.new()
var _horn: MeshInstance3D
var _vestment := ShaderMaterial.new()
var _rays := ShaderMaterial.new()
var _flight := ShaderMaterial.new()
var _strike: MultiMeshInstance3D

func _ready() -> void:
	add_child(_angel)
	_angel.position = THRONE
	_angel.scale = Vector3.ONE * DISTANCE
	_angel.rotation = Vector3(0.27, -0.07, 0)
	_vestment.shader = preload("res://trumpet_herald.gdshader")
	var sculpture := Herald.new()
	_part(sculpture.mantle(), _vestment)
	_horn = _part(sculpture.horn(), _vestment)
	_horn.position = Herald.MOUTH
	_rays.shader = preload("res://trumpet_nimbus.gdshader")
	var sky := QuadMesh.new()
	sky.size = Vector2(32, 38)
	_part(sky, _rays).position = Vector3(-0.15, 1.76, -2.05)
	_flight.shader = preload("res://trumpet_locust.gdshader")
	var near_mesh := _locust(true)
	_flock(_locust(false), 1060, 0.0)
	_flock(near_mesh, 36, 0.5)
	_strike = _flock(near_mesh, 24, 1.0)
	_strike.visible = false

func _part(mesh: Mesh, skin: ShaderMaterial) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = skin
	part.extra_cull_margin = 2.5
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_angel.add_child(part)
	return part

func _flock(mesh: Mesh, count: int, kind: float) -> MultiMeshInstance3D:
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.use_custom_data = true
	group.mesh = mesh
	group.instance_count = count
	if kind < 1.0:
		var extent := Paving.RADIUS + 34.0
		group.custom_aabb = AABB(Vector3(-extent, 0, -extent), Vector3(2 * extent, 44, 2 * extent))
	else:
		var trail := 2.0 * Paving.RADIUS * 0.24 + 3.0
		group.custom_aabb = AABB(Vector3(-3, -3, -trail), Vector3(6, 6, trail + 3))
	var rng := RandomNumberGenerator.new()
	rng.seed = 733 + count
	for i in count:
		group.set_instance_transform(i, Transform3D.IDENTITY)
		group.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), kind))
	var swarm := MultiMeshInstance3D.new()
	swarm.multimesh = group
	swarm.material_override = _flight
	swarm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(swarm)
	return swarm

func _facet(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tone: float, wing := false) -> void:
	st.set_color(Color(tone, 0, 0, float(wing)))
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func _locust(detailed: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tail := Vector3(0, -0.1, -0.59)
	var nose := Vector3(0, -0.065, 0.39)
	var crest := Vector3(0, 0.15, 0.11)
	var belly := Vector3(0, -0.15, 0.08)
	for s: int in [-1, 1]:
		var flank := Vector3(s * 0.14, 0, 0.13)
		_facet(st, nose, flank, crest, 0.64)
		_facet(st, nose, flank, belly, 0.13)
		_facet(st, tail, flank, crest, 0.38)
		_facet(st, tail, flank, belly, 0.07)
		var tip := Vector3(s * 0.92, 0, -0.16)
		var corner := Vector3(s * 0.69, 0.025, -0.32)
		var hinge := Vector3(0, 0.1, 0.17)
		_facet(st, hinge, Vector3(s * 0.71, 0.04, 0.015), tip, 0.54, true)
		_facet(st, hinge, tip, corner, 0.31, true)
		_facet(st, hinge, corner, Vector3(0, 0.08, -0.11), 0.16, true)
		_facet(st, Vector3.ZERO, Vector3(s * 0.57, -0.02, -0.37), Vector3(s * 0.31, 0, -0.51), 0.36, true)
		var knee := Vector3(s * 0.34, 0.15, -0.35)
		_facet(st, flank, knee, belly, 0.22)
		_facet(st, knee, knee + Vector3.DOWN * 0.095, Vector3(s * 0.46, -0.4, -0.19), 0.17)
		if detailed:
			var eye := Vector3(s * 0.089, 0.047, 0.293)
			_facet(st, eye + Vector3.UP * 0.07, eye + Vector3(-s * 0.065, -0.065, 0.057), eye + Vector3(s * 0.073, -0.02, -0.021), 1.0)
			_facet(st, eye, nose, Vector3(s * 0.33, 0.21, 0.69), 0.35)
			for j in 2:
				var joint := Vector3(s * 0.26, -0.1, j * 0.19)
				_facet(st, flank, joint, belly, 0.27)
				_facet(st, joint, joint + Vector3.LEFT * 0.052, Vector3(s * 0.31, -0.32, j * 0.41 - 0.15), 0.21)
			for j in 3:
				var band := flank.lerp(tail, 0.24 + j * 0.18)
				_facet(st, band, band + Vector3.FORWARD * 0.067, Vector3(0, band.y - 0.088, band.z), 0.76)
				var vein := tip.lerp(corner, 0.18 + j * 0.33)
				_facet(st, hinge + Vector3.DOWN * 0.009, vein, vein + Vector3.FORWARD * 0.024, 0.65, true)
	return st.commit()

func advance(age: float, peal: int, warning: float, surge: float, flood: float, attack: float, origin: Vector3, target: Vector3) -> void:
	var breath := smoothstep(0.0, 0.035, warning) * (1.0 - smoothstep(0.04, 0.38, warning))
	var power := 0.75 * breath + 0.47 * warning + surge
	_angel.position.y = THRONE.y + DISTANCE * (0.37 * sin(age * 1.93 - 1.2) + 0.36 * power + 9.0 * flood)
	_angel.rotation.z = 0.036 * sin(age * 0.82)
	_horn.rotation.z = 0.084 + 0.05 * sin(age * 1.67) - 0.22 * power
	_vestment.set_shader_parameter("age", age)
	_vestment.set_shader_parameter("call", power)
	_rays.set_shader_parameter("age", age)
	_rays.set_shader_parameter("call", power)
	_flight.set_shader_parameter("age", age)
	_flight.set_shader_parameter("lift", 0.17 * (7 - peal) + 1.47 * surge + 7.0 * flood)
	_strike.visible = attack >= 0.0
	if _strike.visible:
		var path := target - origin
		var heading := Basis.IDENTITY
		if not path.is_zero_approx():
			var up := Vector3.FORWARD if absf(path.normalized().y) > 0.99 else Vector3.UP
			heading = Basis.looking_at(path, up, true)
		_strike.global_transform = Transform3D(heading, origin.lerp(target, attack))
		_flight.set_shader_parameter("rush", Vector2(attack, path.length()))
