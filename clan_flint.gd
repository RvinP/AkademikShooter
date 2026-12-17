extends SurfaceTool

const SIDES := 16
var _vertices := 0

func _band(y: float, thickness: float, width: float, attach: bool, slant := 0.0) -> void:
	var lash := slant != 0.0
	for i in SIDES:
		var angle := TAU * i / SIDES
		var flake := sin(13.71 * i + y * 157.0)
		var x := cos(angle) * thickness
		var z := sin(angle) * width
		var height := y + slant * sin(angle)
		if lash:
			set_color(Color(0.35, 0.192, 0.082) * (0.87 + 0.13 * cos(angle * 3.0)))
		else:
			x *= 1.0 + 0.19 * flake
			z *= 1.0 + 0.07 * sin(31.0 * y + 3.0 * angle)
			height += 0.004 * flake + 0.021 * sin(angle) * sin(angle) * smoothstep(0.16, 0.21, -y)
			var bevel := smoothstep(0.166, 0.223, -y)
			set_color(Color(0.084, 0.093, 0.101) * (1.0 + 2.8 * bevel + 0.36 * flake))
		set_uv(Vector2(-1.0 + z, height))
		add_vertex(Vector3(x, height, 0.5 + z))
		if attach:
			var a := _vertices - SIDES + i
			var b := _vertices - SIDES + (i + 1) % SIDES
			add_index(a)
			add_index(a + SIDES)
			add_index(b)
			add_index(b)
			add_index(a + SIDES)
			add_index(b + SIDES)
	_vertices += SIDES

func build() -> ArrayMesh:
	begin(Mesh.PRIMITIVE_TRIANGLES)
	set_smooth_group(-1)
	_band(0.094, 0.0, 0.0, false)
	_band(0.077, 0.029, 0.055, true)
	_band(0.040, 0.046, 0.081, true)
	_band(-0.027, 0.046, 0.090, true)
	_band(-0.085, 0.041, 0.079, true)
	_band(-0.154, 0.026, 0.095, true)
	_band(-0.192, 0.014, 0.109, true)
	_band(-0.22, 0.0, 0.113, true)
	for side: float in [-1.0, 1.0]:
		for strand in 3:
			var start := 0.016 - 0.013 * strand
			var radius := 0.055 + side * 0.002
			_band(start, radius, 0.099, false, 0.054 * side)
			_band(start - 0.011, radius, 0.099, true, 0.054 * side)
	generate_normals()
	return commit()
