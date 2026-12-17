extends Node3D

func _tuft(rng: RandomNumberGenerator) -> ArrayMesh:
	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var outward := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var across := outward.cross(Vector3.UP) * rng.randf_range(0.018, 0.045)
		var foot := outward * rng.randf_range(0.035, 0.185)
		var length := rng.randf_range(0.42, 0.93)
		var knee := foot + Vector3.UP * length * 0.59 + outward * 0.06
		var tip := foot + Vector3.UP * length + outward * rng.randf_range(0.11, 0.39)
		for v: Vector3 in [foot - across, foot + across, knee - across, knee - across, foot + across, knee + across, knee - across, knee + across, tip]:
			blades.set_uv(Vector2(0, v.y))
			blades.add_vertex(v)
		if i % 4 == 0:
			var base := tip.lerp(knee, 0.12)
			for v: Vector3 in [base - across * 0.7, base + across * 0.7, tip + Vector3.UP * 0.15 + outward * 0.08]:
				blades.set_uv(Vector2(0, 1))
				blades.add_vertex(v)
	blades.generate_normals()
	var material := ShaderMaterial.new()
	material.shader = preload("res://village_grass.gdshader")
	blades.set_material(material)
	return blades.commit()

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4841
	var tuft := _tuft(rng)
	for x in range(-36, 36, 12):
		for z in range(-24, 48, 12):
			var grass := MultiMesh.new()
			grass.transform_format = MultiMesh.TRANSFORM_3D
			grass.use_colors = true
			grass.mesh = tuft
			grass.instance_count = 600 if x >= 12 or x == -36 else 265
			var count := 0
			for i in grass.instance_count:
				var p := Vector3(x + rng.randf() * 12, 0, z + rng.randf() * 12)
				var edge := absf(p.x - 1.45 * sin(p.z * 0.19))
				if edge < 3.1 or (p.z < -8 and absf(p.x) < 7):
					continue
				var field := p.x > 20.5 + 1.25 * sin(p.z * 0.31) or p.x < -21.5 or (p.z > 33 and absf(p.x) > 5.3)
				var height := rng.randf_range(0.68, 1.34) if field else rng.randf_range(0.16, 0.51)
				height *= 0.9 + 0.16 * sin(p.x + sin(p.z * 0.73))
				var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, height, 1))
				grass.set_instance_transform(count, Transform3D(turn, p))
				grass.set_instance_color(count, Color("72663e").lerp(Color("d79954"), rng.randf()))
				count += 1
			grass.visible_instance_count = count
			var patch := MultiMeshInstance3D.new()
			patch.multimesh = grass
			patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(patch)
