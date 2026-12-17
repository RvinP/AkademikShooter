extends RefCounted

static var _grain: ImageTexture
var material := ShaderMaterial.new()
var _surface := SurfaceTool.new()
var _index := 0

func _init() -> void:
	if not _grain:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.11
		noise.fractal_octaves = 5
		var field := noise.get_seamless_image(256, 256)
		field.generate_mipmaps()
		_grain = ImageTexture.create_from_image(field)
	material.shader = preload("res://worm_tissue.gdshader")
	material.set_shader_parameter("grain", _grain)
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func grow(path: Array[Vector4], base: Color, tip: Color, squash := 1.0, sides := 10, glow := 0.0, turn := Basis.IDENTITY) -> void:
	var right := Vector3.RIGHT
	for ring in path.size():
		var knot := path[ring]
		var center := Vector3(knot.x, knot.y, knot.z)
		var axis := path[mini(ring + 1, path.size() - 1)] - path[maxi(ring - 1, 0)]
		var tangent := Vector3(axis.x, axis.y, axis.z).normalized()
		if absf(tangent.dot(right)) > 0.99:
			right = Vector3.BACK
		var up := tangent.cross(right).normalized()
		right = up.cross(tangent)
		var t := float(ring) / (path.size() - 1)
		var dye := base.lerp(tip, t)
		for i in sides:
			var a := TAU * i / sides
			var fold := sin(5.0 * a + t * 1.3) * 0.052 + sin(3.0 * a - 0.9 * t) * 0.076
			var spoke := right * cos(a) + up * (sin(a) * squash)
			var color := dye * (0.9 + fold + spoke.y * 0.13)
			color.a = glow * t
			_surface.set_color(color)
			_surface.add_vertex(turn * (center + spoke * knot.w * (1.0 + fold)))
			if ring > 0:
				var p := _index + i
				var q := _index + (i + 1) % sides
				_surface.add_index(p - sides)
				_surface.add_index(p)
				_surface.add_index(q - sides)
				_surface.add_index(q - sides)
				_surface.add_index(p)
				_surface.add_index(q)
		_index += sides

func finish() -> ArrayMesh:
	_surface.generate_normals()
	_surface.set_material(material)
	var mesh := _surface.commit()
	_surface.clear()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_index = 0
	return mesh

func attach(host: Node3D, mesh: ArrayMesh = finish()) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	host.add_child(instance)
