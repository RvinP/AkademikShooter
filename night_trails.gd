extends MeshInstance3D

const Props = preload("res://night_props.gd")
const Gear = preload("res://night_gear.gd")
const Relics = preload("res://relic_swarm.gd")
const COLORS := [Color("ff9865"), Color("87ffdc"), Color("ffda6f"), Color("a0dcff"), Gear.VIOLET, Gear.GOLD, Gear.EMBER]
var ribbon := ImmediateMesh.new()
var glow := StandardMaterial3D.new()
var life := 0.0
var slot: int
var frame: Transform3D
var start: Vector3
var hits := 0
var tracing := false

func _ready() -> void:
	mesh = ribbon
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

func begin(tool: int, camera: Camera3D) -> void:
	transform = Transform3D.IDENTITY
	slot = tool
	tracing = true
	frame = camera.global_transform
	start = frame * Vector3(0.26,-0.17,-0.68)
	hits = 0
	life = 1.0
	visible = true
	ribbon.clear_surfaces()
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES, glow)
	if slot == Props.SWORD or slot == Props.BAR:
		var radius := 0.83 if slot == Props.SWORD else 0.47
		var last := frame * Vector3(radius,-0.32,-1.2)
		for i in range(1,12):
			var t := i/11.0
			var point := frame * Vector3(radius*(1-2*t), -0.32+0.48*t+sin(t*PI)*0.12, -1.2)
			_strip(last, point, frame.basis.y * (0.004+sin(t*PI)*0.018))
			last = point
	elif slot == Gear.PRISM:
		for i in range(-2,3):
			_strip(start, frame*Vector3(i*1.5,0,-4), frame.basis.y*0.007)
	elif slot == Gear.BELL:
		position = frame.origin - Vector3.UP*0.7
		for i in 3:
			_ring(Vector3.DOWN*i*0.21, Relics.BELL_RADIUS - i*0.48)

func impact(_index: int, _part: String, point: Vector3, _direction: Vector3, _dead: bool) -> void:
	if not tracing:
		return
	hits += 1
	if slot == Gear.BELL:
		return
	if slot == Gear.PRISM:
		_strip(start, point, frame.basis.y*0.022)
	elif slot == Gear.COMET:
		if hits == 1:
			_strip(start, point, frame.basis.y*0.044)
			_ring(point-Vector3.UP*0.38, Relics.COMET_RADIUS)
			start = point
		else:
			_strip(start, point, frame.basis.y*0.026)
	elif slot == Props.STARS or slot == Props.SPARK:
		_strip(start, point, frame.basis.y*0.012)
		start = point
	for i in 5:
		var ray := frame.basis * Vector3.RIGHT.rotated(Vector3.BACK, i*TAU/5)
		_strip(point+ray*0.06, point+ray*0.23, ray.cross(frame.basis.z)*0.016)

func finish() -> void:
	if hits == 0 and slot in [Props.STARS, Props.SPARK, Gear.COMET]:
		_strip(start, frame*Vector3(0,0,-12), frame.basis.y*(0.044 if slot == Gear.COMET else 0.012))
	ribbon.surface_end()
	tracing = false

func _ring(center: Vector3, radius: float) -> void:
	var last := center + Vector3.RIGHT*radius
	for i in range(1,33):
		var point := center + Vector3.RIGHT.rotated(Vector3.UP, i*TAU/32)*radius
		_strip(last, point, Vector3.UP*0.036)
		last = point

func _strip(a: Vector3, b: Vector3, width: Vector3) -> void:
	ribbon.surface_add_vertex(a-width)
	ribbon.surface_add_vertex(a+width)
	ribbon.surface_add_vertex(b+width)
	ribbon.surface_add_vertex(a-width)
	ribbon.surface_add_vertex(b+width)
	ribbon.surface_add_vertex(b-width)

func advance(delta: float) -> void:
	if life > 0:
		var fade := 11.0 if slot == Props.SPARK else 6.0
		if slot == Gear.BELL:
			fade = 3.0
		life = maxf(0,life-delta*fade)
		if slot == Gear.BELL:
			scale = Vector3.ONE * (1.0 - 0.86*life*life)
		glow.albedo_color = Color(COLORS[slot],life)
		visible = life > 0
