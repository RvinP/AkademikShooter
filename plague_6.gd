extends Node3D

const TITLE := "Widmowa konnica"
const TIP := "Uciekaj w bok przed szarżą!"
const Carving = preload("res://plague_6_carving.gd")
const SPACING := 2.4
const GRIP := Vector3(0.94, 3.26, 0.35)
const TIP_REACH := 4.6

class Horseman extends MeshInstance3D:
	var lance: MeshInstance3D
	var legs: Array[MeshInstance3D] = []
	var next_cut := -3

var _riders: Array[Horseman] = []
var _veil := ShaderMaterial.new()

func _ready() -> void:
	_veil.shader = preload("res://plague_6.gdshader")
	var body := Carving.mount(GRIP)
	var lance := Carving.lance(TIP_REACH)
	var thigh := Carving.thigh()
	var shank := Carving.shank()
	for lane in range(-1, 2):
		var rider := Horseman.new()
		_fit(rider, self, body)
		rider.position.x = lane * SPACING
		rider.lance = _fit(MeshInstance3D.new(), rider, lance)
		rider.lance.position = GRIP
		for i in 4:
			rider.legs.append(_fit(MeshInstance3D.new(), self, thigh))
			rider.legs.append(_fit(MeshInstance3D.new(), self, shank))
		_riders.append(rider)

func _fit(part: MeshInstance3D, parent: Node3D, mesh: ArrayMesh) -> MeshInstance3D:
	part.mesh = mesh
	part.material_override = _veil
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func advance(game, _before: float, age: float) -> void:
	_veil.set_shader_parameter("age", age)
	var foot := to_local(game.player.position)
	var run := clampf(age - 0.4, 0.0, 1.0)
	var lead := -7.8 + 6.0 * run * run + 12.0 * maxf(age - 1.4, 0.0)
	for rider in _riders:
		var z := lead - 0.5 * absf(rider.position.x)
		var cut := rider.next_cut * 2.1
		if rider.next_cut <= 2 and z >= cut:
			game.scar(Vector3(rider.position.x, 0, cut), 1.75)
			rider.next_cut += 1
		_pose(rider, game.ground, z, age, run)
		if age >= 0.8 and age < 2.63 and _trampled(rider, foot):
			game._hurt(30)

func _trampled(rider: Horseman, foot: Vector3) -> bool:
	var offset := foot - rider.position
	if absf(offset.y) > 4:
		return false
	if absf(offset.x) <= SPACING * 0.5 and offset.z >= -1.65 and offset.z <= 1.95:
		return true
	if absf(offset.x - GRIP.x) > 0.48:
		return false
	var shaft := rider.transform * rider.lance.transform
	var point := shaft * (Vector3.BACK * TIP_REACH)
	var closest := Geometry3D.get_closest_points_between_segments(
		shaft.origin, point, foot + Vector3.UP * 0.29, foot + Vector3.UP * 1.51)
	return closest[0].distance_squared_to(closest[1]) <= 0.48 * 0.48

func _pose(rider: Horseman, ground, z: float, age: float, run: float) -> void:
	var phase := age * 14.8 + rider.position.x * 0.62
	var rear := sin(PI * minf(age / 0.79, 1.0))
	var stride := smoothstep(0.0, 0.78, run)
	rider.position.z = z + 0.7 * rear
	rider.position.y = ground.height_at(rider.global_position) + 0.42 * rear + stride * (0.11 + 0.1 * cos(phase * 2.0))
	rider.rotation.x = -0.35 * rear + 0.045 * stride * sin(phase)
	rider.lance.rotation.x = lerpf(-1.06, 0.43, smoothstep(0.32, 1.09, age))
	for i in 4:
		var side := -1 if i % 2 == 0 else 1
		var front := 1 if i < 2 else -1
		var beat := phase + side * 0.48 + (0.0 if front > 0 else PI)
		var lift := stride * maxf(0.0, -sin(beat)) + (1.45 * rear if front > 0 else 0.0)
		var hip := rider.transform * Vector3(side * 0.46, 2.04, front * 1.02)
		var hoof := Vector3(rider.position.x + side * 0.54, 0, z + front * 1.08 + stride * cos(beat))
		hoof.y = ground.height_at(to_global(hoof)) + 0.81 * lift
		var knee := hip.lerp(hoof, 0.54) + Vector3(side * 0.05, 0.18 * lift, front * (0.17 + lift * 0.53))
		_span(rider.legs[2 * i], hip, knee)
		_span(rider.legs[2 * i + 1], knee, hoof)

func _span(part: MeshInstance3D, start: Vector3, end: Vector3) -> void:
	var axis := end - start
	var frame := Basis(Quaternion(Vector3.BACK, axis.normalized()))
	frame.z = axis
	part.transform = Transform3D(frame, start)
