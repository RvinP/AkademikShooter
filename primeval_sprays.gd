extends RefCounted

var _rng := RandomNumberGenerator.new()
var _material := ShaderMaterial.new()
var _st := SurfaceTool.new()
var _count := 0

func _init() -> void:
	_rng.seed = 72639
	_material.shader = preload("res://primeval_needles.gdshader")
	_material.set_shader_parameter("spray", _needles())

func _stroke(image: Image, start: Vector2, end: Vector2, width: int) -> void:
	var delta := end - start
	var steps := ceili(maxf(absf(delta.x), absf(delta.y)))
	for i in steps:
		var p := Vector2i(start + delta * (float(i) / steps))
		image.fill_rect(Rect2i(p, Vector2i.ONE * width), Color.WHITE)

func _needles() -> ImageTexture:
	var image := Image.create_empty(384, 192, false, Image.FORMAT_L8)
	_stroke(image, Vector2(0, 94), Vector2(380, 94), 4)
	for side: int in [-1, 1]:
		for i in 28:
			var foot := Vector2(i * 12 + _rng.randf_range(0.0, 8.0), 96)
			var length := (1.0 - i / 33.0) * _rng.randf_range(49.0, 83.0)
			var step := Vector2(length * 0.79 + 18.0, side * length)
			_stroke(image, foot, foot + step, 3)
			for j in 17:
				var p := foot + step * (j / 17.0)
				var span := _rng.randf_range(6.0, 17.0) * (1.0 - j * 0.024)
				_stroke(image, p, p + Vector2(span, side * span * 0.18), 2)
				_stroke(image, p, p + Vector2(span * 0.18, side * span), 2)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func begin() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_material(_material)
	_count = 0

func finish(mesh: ArrayMesh = null) -> ArrayMesh:
	return _st.commit(mesh)

func crown(root: Vector3, fullness: float, phase: float) -> void:
	for i in 6:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, phase + i * TAU / 6 + _rng.randf_range(-0.19, 0.19))
		var length := (1.15 + fullness * 4.1) * _rng.randf_range(0.73, 1.16)
		var drop := _rng.randf_range(0.13, 0.48) * fullness - 0.09
		var bend := (ray - Vector3.UP * drop) * length
		var origin := root + Vector3.UP * _rng.randf_range(-0.46, 0.46)
		var width := ray.cross(Vector3.UP) * length
		_spray(origin, bend, width * 0.39, -length * 0.16)
		_spray(origin, bend, width * 0.09 + Vector3.UP * length * 0.28, -length * 0.16)

func fern() -> ArrayMesh:
	begin()
	for i in 11:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var bend := ray * _rng.randf_range(0.48, 0.92) + Vector3.UP * _rng.randf_range(0.22, 0.79)
		_spray(Vector3.ZERO, bend, ray.cross(Vector3.UP) * 0.21, 0.21)
	return finish()

func _spray(root: Vector3, axis: Vector3, width: Vector3, bow: float) -> void:
	_st.set_color(Color.WHITE * _rng.randf_range(0.56, 1.0))
	for i in 3:
		var t := i * 0.5
		var center := root + axis * t
		if i == 1:
			center.y += bow
		_st.set_uv(Vector2(t, 0))
		_st.add_vertex(center - width)
		_st.set_uv(Vector2(t, 1))
		_st.add_vertex(center + width)
	for index: int in [0, 1, 2, 1, 3, 2, 2, 3, 4, 3, 5, 4]:
		_st.add_index(_count + index)
	_count += 6
