extends Node3D

var sphere := SphereMesh.new()
var paints: Dictionary[Color, StandardMaterial3D] = {}

func _init() -> void:
	sphere.radius = 0.21
	sphere.height = 0.42
	sphere.radial_segments = 12
	sphere.rings = 6

func launch(origin: Vector3, destination: Vector3, color: Color) -> void:
	if not paints.has(color):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.emission_enabled = true
		paint.emission = color * 2.5
		paints[color] = paint
	var spark := MeshInstance3D.new()
	spark.mesh = sphere
	spark.material_override = paints[color]
	add_child(spark)
	spark.global_position = origin
	spark.look_at(destination)
	var glow := OmniLight3D.new()
	glow.light_color = color
	glow.omni_range = 1.8
	spark.add_child(glow)

func advance(delta: float, viewer: Vector3) -> bool:
	var touched := false
	for spark: Node3D in get_children():
		spark.translate(Vector3.FORWARD * 5.2 * delta)
		var point := spark.global_position
		if point.distance_squared_to(viewer) < 0.54 * 0.54:
			touched = true
			spark.queue_free()
		elif point.y <= 0 or absf(point.x) > 10 or point.z < -16 or point.z > 7:
			spark.queue_free()
	return touched
