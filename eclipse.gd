extends RefCounted

const Plaza = preload("res://night_campus.gd")

static func apply_to(parent: Node3D) -> void:
	var world: WorldEnvironment = parent.find_children("*", "WorldEnvironment", false, false)[0]
	var env := world.environment
	var lights := parent.find_children("*", "DirectionalLight3D", false, false)
	var sun: DirectionalLight3D
	var azimuth := 10.0
	if lights.is_empty():
		sun = DirectionalLight3D.new()
		sun.shadow_enabled = true
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = 88
		sun.light_energy = 0.39
		parent.add_child(sun)
	else:
		azimuth = 19.0 if parent is Plaza else 14.5
		if not parent is Plaza:
			env.sky_rotation.x = deg_to_rad(7.0)
		sun = lights[0]
		sun.light_energy = 0.65
		env.ambient_light_color = Color("99bafa")
		env.ambient_light_energy = 0.34
		env.fog_light_color = Color("668bcc")
		env.fog_light_energy = 0.51
		env.fog_density = 0.019
	sun.rotation_degrees = Vector3(-27.35 - rad_to_deg(env.sky_rotation.x), 180.0 - azimuth, 0)
	sun.light_color = Color("9ec3ff")
	sun.light_angular_distance = 1.2
	var material := ShaderMaterial.new()
	material.shader = preload("res://eclipse.gdshader")
	material.set_shader_parameter("harbor", preload("res://art/eclipse.png"))
	material.set_shader_parameter("azimuth", deg_to_rad(azimuth))
	env.background_mode = Environment.BG_SKY
	env.fog_sky_affect = 0.0
	if not env.sky:
		env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky.sky_material = material
