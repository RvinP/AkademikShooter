extends MeshInstance3D

const EXIT := Vector3(0, 0, -2440)
const THRESHOLD := AABB(EXIT + Vector3(-5, -0.5, -3), Vector3(10, 4, 3))
const PROFILE := [
	Vector3(10, 0, -17), Vector3(16, 8, -14), Vector3(18, 12, -9),
	Vector3(19, 14, -4), Vector3(17, 13, 1), Vector3(14, 11, 4),
	Vector3(10, 10, 5), Vector3(7, 8.5, 6), Vector3(5, 7.6, 6),
	Vector3(4.4, 6.7, 4), Vector3(3.9, 6, 1), Vector3(4, 5.3, -2),
	Vector3(3.1, 4.7, -5), Vector3(3.3, 5, -8), Vector3(2, 0, -11)
]

func _ready() -> void:
	position = EXIT
	mesh = _cliff()
	create_trimesh_collision()

func _cliff() -> ArrayMesh:
	const SPAN := 64
	const STEPS := 4
	var noise := FastNoiseLite.new()
	noise.frequency = 0.39
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in (PROFILE.size() - 1) * STEPS + 1:
		var band := mini(floori(float(j) / STEPS), PROFILE.size() - 2)
		var ring: Vector3 = PROFILE[band].lerp(PROFILE[band + 1], float(j) / STEPS - band)
		var outside := smoothstep(5, 15, ring.x)
		var teeth := (band == 9 or band == 12) and j % STEPS == 0
		var interior := smoothstep(7, 10, float(j) / STEPS)
		for i in SPAN + 1:
			var angle := PI * i / SPAN
			var arch := Vector2(-cos(angle), pow(maxf(0, sin(angle)), 0.74))
			var p := Vector3(arch.x * ring.x, arch.y * ring.y - 0.85, ring.z)
			var breakage := noise.get_noise_3dv(p) + 0.28 * noise.get_noise_3dv(p * 3.5)
			var ridge := noise.get_noise_2d(p.x - p.y * 0.34, p.z * 0.42)
			var cut := (breakage + ridge) * (0.53 + outside * 1.55)
			p.x += arch.x * cut + p.y * 0.12 * outside
			p.y += arch.y * (cut + outside * 1.4 * sin(angle * 5.0))
			p.z += (0.7 + outside * 1.9) * (ridge - breakage)
			if ring.y == 0:
				p.y = -0.85
			elif teeth:
				p.y -= arch.y * pow(absf(sin(i * 5.17)), 8) * 1.6
			st.set_uv(Vector2(interior, breakage))
			st.add_vertex(p)
			if i and j:
				var a := j * (SPAN + 1) + i - SPAN - 2
				st.add_index(a)
				st.add_index(a + 1)
				st.add_index(a + SPAN + 1)
				st.add_index(a + SPAN + 1)
				st.add_index(a + 1)
				st.add_index(a + SPAN + 2)
	st.generate_normals()
	return st.commit()

func light_trail(markers: Array[Vector2]) -> void:
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color("443427")
	frame.metallic = 0.46
	var flame := ShaderMaterial.new()
	flame.shader = preload("res://forest_mouth_fire.gdshader")
	var haze := QuadMesh.new()
	haze.size = Vector2(2.6, 3.4)
	haze.material = flame
	var post := CylinderMesh.new()
	post.radial_segments = 8
	post.bottom_radius = 0.13
	post.top_radius = 0.068
	post.height = 1.15
	post.material = frame
	var cup := CylinderMesh.new()
	cup.radial_segments = 10
	cup.bottom_radius = 0.09
	cup.top_radius = 0.29
	cup.height = 0.29
	cup.material = frame
	var posts := StaticBody3D.new()
	add_child(posts)
	markers.append_array([Vector2(1.9,41),Vector2(-2.2,33),Vector2(2.1,25),Vector2(-2.3,17),Vector2(-3.3,9),Vector2(3.3,9),Vector2(1.9,-6)])
	for foot in markers:
		var base := Vector3(foot.x, 0, foot.y)
		var scale_y := 1.44 if foot.y == 9 else 1.0
		var pole := MeshInstance3D.new()
		pole.mesh = post
		pole.scale.y = scale_y
		pole.position = base + Vector3.UP * post.height * scale_y * 0.5
		add_child(pole)
		var shape := CylinderShape3D.new()
		shape.radius = 0.13
		shape.height = post.height * scale_y
		var solid := CollisionShape3D.new()
		solid.shape = shape
		solid.position = pole.position
		posts.add_child(solid)
		var bowl := MeshInstance3D.new()
		bowl.mesh = cup
		bowl.position = base + Vector3.UP * post.height * scale_y
		add_child(bowl)
		var fire := OmniLight3D.new()
		fire.distance_fade_enabled = true
		fire.distance_fade_begin = 20.0
		fire.distance_fade_length = 9.0
		fire.position = bowl.position + Vector3.UP * 0.47
		fire.light_color = Color("ff862f")
		fire.light_energy = 6.8 if foot.y == 9 else 3.8
		fire.omni_range = 7.5 if foot.y == 9 else 4.8
		add_child(fire)
		var glow := MeshInstance3D.new()
		glow.position = fire.position + Vector3.UP * 0.51
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.mesh = haze
		add_child(glow)
