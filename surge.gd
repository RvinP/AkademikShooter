extends Node3D

var _sea := ShaderMaterial.new()
var _spray := ShaderMaterial.new()

func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.06
	noise.fractal_octaves = 4
	var image := noise.get_seamless_image(256, 256)
	image.generate_mipmaps()
	var turbulence := ImageTexture.create_from_image(image)
	_sea.shader = preload("res://surge_sea.gdshader")
	_spray.shader = preload("res://surge_spray.gdshader")
	var ocean := PlaneMesh.new()
	ocean.size = Vector2(280, 320)
	ocean.subdivide_width = 279
	ocean.subdivide_depth = 319
	var mist := QuadMesh.new()
	mist.size = Vector2(420, 26)
	mist.subdivide_width = 359
	for surface: PrimitiveMesh in [ocean, mist]:
		surface.material = _sea if surface == ocean else _spray
		surface.material.set_shader_parameter("turbulence", turbulence)
		var mesh := MeshInstance3D.new()
		mesh.mesh = surface
		mesh.custom_aabb = AABB(Vector3(-470, -3, -510), Vector3(940, 74, 950))
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)
	advance(0.0)

func _motion(t: float) -> Vector3:
	return Vector3(t, -140.0 + 39.0 * (t - 2.5), smoothstep(0.2, 2.4, t))

func advance(t: float) -> void:
	var motion := _motion(t)
	_sea.set_shader_parameter("motion", motion)
	_spray.set_shader_parameter("motion", motion)

func height_at(point: Vector3, t: float) -> float:
	var motion := _motion(t)
	var x := point.x
	var z := point.z
	var d := motion.y - z + 6.0 * sin(0.067 * x + 0.58 * t) + 1.75 * sin(0.24 * x - 0.97 * t)
	var crest := 18.0 + 4.8 * sin(0.09 * x + 1.3 * t) + 2.6 * sin(0.31 * x - 0.95 * t)
	var swell := 0.79 * sin(0.083 * x + 0.235 * z - 1.52 * t)
	swell += 0.46 * sin(-0.26 * x + 0.32 * z - 1.97 * t)
	swell += 0.24 * sin(0.48 * x + 0.62 * z - 2.76 * t)
	return -2.5 + motion.z * smoothstep(-16.0, 2.0, d) * (26.5 + swell + crest * (1.0 - smoothstep(2.0, 33.0, d)))
