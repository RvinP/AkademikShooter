extends "res://primeval.gd"

const Basin = preload("res://underforest_basin.gdshader")
var _limestone: ShaderMaterial
var _column: Mesh
var _vaults: Dictionary[int,Vault] = {}
var _vault: Vault

class Vault extends "res://grotto.gd":
	var sections := PackedVector3Array()
	var west := INF
	var east := -INF

	func _ready() -> void:
		_rng.seed = 7341 + int(position.z)
		_fold.seed = 549
		_fold.frequency = 0.19
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var anchors := PackedVector3Array()
		for i in sections.size():
			var section := sections[i]
			west = minf(west,section.x-section.y)
			east = maxf(east,section.x+section.y)
			_band(section,16-i,anchors)
		if position.z == 0 or position.z+16-(sections.size()-1) == Trail.NORTH:
			_cap(position.z == 0)
		_finish(false).create_trimesh_collision()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in anchors:
			_dripstone(p)
		_finish(false)
		var middle := sections[mini(16,sections.size()-1)]
		var foot := Vector3(_rng.randf_range(-3.3,3.3),0,_rng.randf_range(-6,4))
		var source := Vector3(-foot.x*0.5,middle.z+3,foot.z-3)
		_shaft(foot,source)
		var beam: SpotLight3D = get_child(-1)
		beam.spot_range = source.y*1.6
		beam.spot_angle = rad_to_deg(atan(6.7/source.y))
		beam.light_energy = 11.0
		beam.distance_fade_enabled = true
		beam.distance_fade_begin = source.y+30
		beam.distance_fade_length = 30
		_sunrise.position = source-Vector3.UP*5
		_sunrise.light_color = Color("4fb6ce")
		_sunrise.light_energy = 5.2
		_sunrise.omni_range = 9.0
		_sunrise.distance_fade_enabled = true
		_sunrise.distance_fade_begin = beam.distance_fade_begin
		_sunrise.distance_fade_length = beam.distance_fade_length
		add_child(_sunrise)
		_drift(_stone.get_shader_parameter("flow"))

	func column() -> Mesh:
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_spike(Vector3.DOWN*0.3,Vector3.UP*18,0.59,LIMESTONE)
		_spike(Vector3.UP*14,Vector3.DOWN,0.79,LIMESTONE)
		for i in 9:
			var foot := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/9)*0.43
			var tip := foot*0.7+Vector3.UP*_rng.randf_range(1.7,8.0)
			_spike(foot+Vector3.DOWN*0.2,tip,0.16,LIMESTONE)
			_spike(foot+Vector3.UP*13,tip+Vector3.UP,0.29,LIMESTONE)
		_st.set_material(_stone)
		_st.generate_normals()
		return _st.commit()

	func _band(section: Vector3, z: int, anchors: PackedVector3Array) -> void:
		var world_z := z+position.z
		for i in range(-3,ARCH_STEPS+4):
			var angle := PI*clampi(i,0,ARCH_STEPS)/ARCH_STEPS
			var wall := mini(i,ARCH_STEPS-i)
			var side := -cos(angle)
			var y := 3.2+(section.z-3.2)*sin(angle)
			var x := section.x + side*section.y
			var flute := _fold.get_noise_2d(x*1.7,world_z*2.7)
			if wall < 0:
				y = [-0.38,0.64,1.74][wall+3]
				x -= side*(1.64 if wall == -3 else 0.41 if wall == -2 else 0.0)
			var fold := _fold.get_noise_3d(x,y*1.8,world_z)
			var rise := smoothstep(2.5,12.0,y)
			var p := Vector3(x-position.x,y,z)
			p.x += (fold+flute*0.57)*(0.86+rise*3.4)
			p.y += (fold*0.69+flute*0.37)*(0.32+rise*minf(section.z*0.22,7.0))
			_vertex(p,LIMESTONE,0.92+fold*0.42+flute*0.28)
			if p.y > 4.9 and _rng.randf() < 0.039:
				anchors.append(p)
		if z != 16:
			_join(ARCH_STEPS+7,false)

	func _cap(back: bool) -> void:
		const WIDTH := ARCH_STEPS+7
		var start := 0 if back else _vertices-WIDTH
		var end := _vertices
		_vertex(Vector3(0,-0.6,16 if back else Trail.NORTH-position.z),LIMESTONE)
		for i in WIDTH-1:
			_st.add_index(start+i+int(back))
			_st.add_index(start+i+int(not back))
			_st.add_index(end)

func _ready() -> void:
	super._ready()
	_earth.shader = Basin
	_earth.set_shader_parameter("patina",_patina)
	_stone.surface_set_material(0,_material(preload("res://forest_mouth.gdshader")))
	var water := _material(Basin)
	water.set_shader_parameter("lake",true)
	for child in get_children():
		if child is Trail.Tarns:
			for lake in child.get_children():
				for shore in lake.get_children():
					if shore is MeshInstance3D and shore.material_override is ShaderMaterial and shore.material_override.shader == preload("res://tarn_water.gdshader"):
						shore.material_override = water

func _dawn() -> void:
	super._dawn()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("09111b")
	_env.sky = null
	_env.ambient_light_color = Color("92adca")
	_env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	_env.fog_sun_scatter = 0
	_sun.rotation_degrees = Vector3(-42,-53,0)
	_sun.light_color = Color("92d9f6")
	_limestone = _material(preload("res://grotto_limestone.gdshader"))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.046
	var silt := noise.get_seamless_image(256,256)
	silt.generate_mipmaps()
	_limestone.set_shader_parameter("flow",ImageTexture.create_from_image(silt))

func follow(foot: Vector3) -> void:
	if absf(foot.z-_light_z) >= 1.0:
		_light_z = foot.z
		var opening := smoothstep(10,48,_section(foot.z).z)
		_sun.light_energy = lerpf(0.52,0.87,opening)
		_env.ambient_light_energy = lerpf(0.33,0.45,opening)
		_env.fog_light_color = Color("2e3247").lerp(Color("30616a"),opening)
		_env.fog_light_energy = 0.77
		_env.fog_density = lerpf(0.037,0.019,opening)
	super.follow(foot)

func _section(z: float) -> Vector3:
	var road := Trail.road(z)
	var swell := sin(z*0.024) + 0.56*cos(z*0.043+0.88) + 0.25*sin(z*0.079)
	var hall := smoothstep(0.18,1.13,swell)
	var width := 9.2+1.9*sin(z*0.19)+hall*(37+8*sin(z*0.047))
	var crown := 8.8+2.1*sin(z*0.12+0.47)+hall*(33+7*cos(z*0.051))
	var center := road+sin(z*0.071)*(1.3+hall*9)
	var section := Vector3(center,width,crown)
	for site: Vector3 in Trail.TOWNS:
		if absf(z-site.z) < 92:
			var camp := Vector3(site.x,57+4*sin(z*0.084),43+9*sin(z*0.047))
			return camp.lerp(section,smoothstep(42,92,absf(z-site.z)))
	for site: Vector3 in Trail.LAKES:
		if absf(z-site.z) < 126:
			var lake := Vector3(site.x*0.5,76+4*sin(z*0.093),61+8*sin(z*0.055))
			return lake.lerp(section,smoothstep(65,126,absf(z-site.z)))
	return Vector3(0,21,24).lerp(section,smoothstep(8,47,z-Mouth.EXIT.z))

func _queue_tiles() -> void:
	for row: int in _vaults.keys():
		if absi(row-_center.y) > RADIUS:
			_vaults[row].queue_free()
			_vaults.erase(row)
	super._queue_tiles()

func _build(key: Vector2i) -> void:
	var z := key.y*TILE
	if z > 0 or z+16 < Trail.NORTH:
		return
	if not _vaults.has(key.y):
		_vault = Vault.new()
		_vault._stone = _limestone
		_vault.position = Vector3(Trail.road(z),0,z)
		for at in range(z+16,maxi(z-16,Trail.NORTH)-1,-1):
			_vault.sections.append(_section(at))
		_vaults[key.y] = _vault
		add_child(_vault)
		if not _column:
			_column = _vault.column()
	else:
		_vault = _vaults[key.y]
	var x := key.x*TILE
	if x+16 >= _vault.west and x-16 <= _vault.east:
		super._build(key)

func _profile(p: Vector3) -> Vector3:
	return _vault.sections[clampi(roundi(_vault.position.z+16-p.z),0,_vault.sections.size()-1)]

func _reserved(p: Vector3, radius: float) -> bool:
	var section := _profile(p)
	return absf(p.x-section.x)+radius+2.2 >= section.y or _glade(p) < 3.1+radius or Trail.clear_land(p) or CLIFF.has_point(Vector2(p.x,p.z)) or p.length_squared() < 100

func _batch(mesh: Mesh, poses: Array[Transform3D], distance: float, shadows := false) -> void:
	if mesh not in _trees:
		super._batch(mesh,poses,distance,shadows)
		return
	var pillars: Array[Transform3D] = []
	var trees: Array[Transform3D] = []
	for pose in poses:
		var section := _profile(pose.origin)
		var side := (pose.origin.x-section.x)/section.y
		var ceiling := section.z*sqrt(maxf(0,1.0-side*side))
		if ceiling < 1:
			continue
		if ceiling < 21:
			pose.basis.y.y = ceiling/10.0
			pillars.append(pose)
		else:
			pose.basis.y.y = minf(pose.basis.y.y,ceiling/39.0)
			trees.append(pose)
	super._batch(mesh,trees,distance,shadows)
	super._batch(_column,pillars,distance,shadows)

func _meadow(corner: Vector3, tuft: Mesh, fern: Mesh) -> void:
	if _profile(corner+Vector3(16,0,16)).z >= 21:
		super._meadow(corner,tuft,fern)
