extends Node3D

class Batch extends MultiMeshInstance3D:
	var shots := PackedVector4Array()
	var skin := ShaderMaterial.new()
	var cursor := 0
	var clock := 0.0
	var lifetime: float

	func _init(shape: Mesh, shader: Shader, capacity: int, duration: float) -> void:
		lifetime = duration
		shots.resize(capacity)
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = shape
		multimesh.instance_count = capacity
		multimesh.visible_instance_count = 0
		skin.shader = shader
		material_override = skin
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		top_level = true

	func launch(pose: Transform3D, color: Color) -> void:
		shots[cursor] = Vector4(color.r, color.g, color.b, clock)
		skin.set_shader_parameter(&"shots", shots)
		multimesh.set_instance_transform(cursor, pose)
		if cursor == multimesh.visible_instance_count:
			multimesh.visible_instance_count += 1
		cursor = (cursor + 1) % shots.size()

	func advance(delta: float) -> void:
		var count := multimesh.visible_instance_count
		if count == 0:
			return
		clock += delta / lifetime
		if clock - shots[cursor - 1].w >= 1.0:
			multimesh.visible_instance_count = 0
			cursor = 0
			clock = 0.0
		skin.set_shader_parameter(&"clock", clock)

var _beams: Batch
var _pulses: Batch

func _ready() -> void:
	var ribbon := PlaneMesh.new()
	ribbon.subdivide_depth = 47
	ribbon.custom_aabb = AABB(Vector3(-4, -4, -1), Vector3(8, 8, 1))
	_beams = Batch.new(ribbon, preload("res://plaza_nova_beam.gdshader"), 24, 0.25)
	_pulses = Batch.new(_crown(), preload("res://plaza_nova_pulse.gdshader"), 12, 0.55)
	add_child(_beams)
	add_child(_pulses)

func beam(start: Vector3, end: Vector3, color: Color, width: float) -> void:
	var ray := end - start
	var span := ray.length()
	if span < 0.001:
		return
	var up := Vector3.RIGHT if absf(ray.y) > 0.99 * span else Vector3.UP
	var frame := Basis.looking_at(ray, up) * Basis.from_scale(Vector3(width, width, span))
	_beams.launch(Transform3D(frame, start), color)

func pulse(center: Vector3, radius: float, color: Color) -> void:
	_pulses.launch(Transform3D(Basis.from_scale(Vector3.ONE * radius), center), color)

func advance(delta: float) -> void:
	_beams.advance(delta)
	_pulses.advance(delta)

func _crown() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for strip in 115:
		var segments := 128 if strip < 2 else (10 if strip >= 3 and strip < 43 else 1)
		for step in segments + 1:
			var t := float(step) / segments
			var i := vertices.size()
			vertices.append(Vector3(-1, t, strip))
			vertices.append(Vector3(1, t, strip))
			if step < segments:
				indices.append(i)
				indices.append(i + 1)
				indices.append(i + 2)
				indices.append(i + 2)
				indices.append(i + 1)
				indices.append(i + 3)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(Vector3(-1.2, -0.5, -1.2), Vector3(2.4, 1.6, 2.4))
	return mesh
