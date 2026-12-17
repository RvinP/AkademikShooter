extends Node3D

const Tissue = preload("res://worm_tissue.gd")
const BONE := Color("ffe1ab")
const FAT := Color("d09c80")
const MEAT := Color("bd4840")
const BLOOD := Color("642027")
const GUT := Color("210e15")
const SPANS := 50
const STEP := 2.0

var head := Node3D.new()
var skin := ShaderMaterial.new()
var spine := PackedVector3Array()
var _jaws: Array[Node3D] = []
var _heart := Node3D.new()
var _light := OmniLight3D.new()
var _body := MultiMesh.new()
var _pool := MeshInstance3D.new()
var _blood := ShaderMaterial.new()
var _warning := OmniLight3D.new()

func setup(reach: float) -> void:
	var tissue := Tissue.new()
	var grain: Texture2D = tissue.material.get_shader_parameter("grain")
	skin.shader = preload("res://roof_worm_skin.gdshader")
	skin.set_shader_parameter("grain", grain)
	tissue.material = skin.duplicate()
	_body.transform_format = MultiMesh.TRANSFORM_3D
	_body.mesh = _vertebra(tissue)
	_body.instance_count = SPANS - 2
	var trunk := MultiMeshInstance3D.new()
	trunk.multimesh = _body
	add_child(trunk)
	spine.resize(SPANS + 1)
	tissue.material = skin
	add_child(head)
	_maw(tissue)
	head.add_child(_light)
	_light.position.z = 2.1
	_light.omni_range = 8.5
	_light.light_color = Color("ff6740")
	var stain_mesh := PlaneMesh.new()
	stain_mesh.size = Vector2.ONE * reach * 2.2
	_pool.mesh = stain_mesh
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blood.shader = preload("res://roof_worm_stain.gdshader")
	_blood.set_shader_parameter("grain", grain)
	_pool.material_override = _blood
	add_child(_pool)
	_warning.position.y = 0.87
	_warning.light_color = Color("ff2c16")
	_warning.omni_range = reach * 1.62
	_pool.add_child(_warning)

func _vertebra(t: Tissue) -> ArrayMesh:
	t.grow([Vector4(0,0,-2.36,0.02), Vector4(0,0,-1.69,1.64), Vector4(0,0,-1.18,2.1), Vector4(0,0,-0.65,2.43), Vector4(0,0,-0.54,2.31), Vector4(0,0,-0.26,2.48), Vector4(0,0,0.28,2.56), Vector4(0,0,0.62,2.21), Vector4(0,0,1.07,2.09), Vector4(0,0,1.86,1.68), Vector4(0,0,2.26,0.02)], GUT, MEAT, 0.95, 32)
	for i in 16:
		var turn := Basis(Vector3.BACK, TAU * i / 16)
		var k := sin(i * 5.3) * 0.17
		t.grow([Vector4(-0.4,1.62,-1.63,0.16), Vector4(-0.14,2.22,-0.88,0.45), Vector4(0,2.45+k,-0.33,0.57), Vector4(0.13,2.47+k,0.13,0.49), Vector4(0.36,2.12,0.66,0.37), Vector4(0.32,1.6,1.54,0.06)], FAT if i % 3 else MEAT, BLOOD, 0.65, 8, 0, turn)
		if i % 2 == 0:
			t.grow([Vector4(0,2.15,0.43,0.39), Vector4(0,2.68,0.19,0.32), Vector4(0,2.99+k,-0.21,0.19), Vector4(-0.09,3.2+k,-0.79,0.09), Vector4(-0.24,3.15,-1.24,0.008)], BLOOD, BONE, 0.83, 8, 0, turn)
	return t.finish()

func _maw(t: Tissue) -> void:
	t.grow([Vector4(0,0,-5,1.74), Vector4(0,0,-3.93,2.25), Vector4(0,0,-3.2,2.54), Vector4(0,0,-2.65,2.47), Vector4(0,0,-2.4,2.86), Vector4(0,0,-1.56,3.06), Vector4(0,0,-0.69,2.94), Vector4(0,0,0.21,2.64), Vector4(0,0,0.51,2.1)], GUT, FAT, 0.95, 52)
	t.grow([Vector4(0,0,-2.65,0.01), Vector4(0,0,-2.4,0.79), Vector4(0,0,-1.94,1.1), Vector4(0,0,-1.29,1.2), Vector4(0,0,-0.84,1.16), Vector4(0,0,-0.56,1.61), Vector4(0,0,-0.12,1.48), Vector4(0,0,0.04,1.92), Vector4(0,0,0.38,1.72), Vector4(0,0,0.51,2.1)], GUT, MEAT, 0.95, 52)
	for i in 28:
		var turn := Basis(Vector3.BACK, TAU * i / 28)
		var k := 0.23 * sin(5.2 * i)
		t.grow([Vector4(-0.21,1.95,-4.24,0.09), Vector4(-0.26,2.43,-3.11,0.21), Vector4(0,2.9+k,-2.03,0.4), Vector4(0.06,2.97+k,-1.31,0.28), Vector4(0.19,2.78,-0.56,0.16), Vector4(0.19,2.4,0.26,0.04)], BLOOD, FAT, 0.82, 9, 0, turn)
	for row in 3:
		var count := 31 - row * 7
		var r := 1.95 - row * 0.34
		var z := 0.26 - row * 0.65
		for i in count:
			var turn := Basis(Vector3.BACK, TAU * (i + row * 0.4) / count)
			var depth := 0.76 + 0.15 * sin(i * 2.6) - 0.16 * row
			t.grow([Vector4(0,r,z-0.12,0.16), Vector4(0,r-0.17,z+0.13,0.15), Vector4(0.02,r-0.38,z+0.22,0.096), Vector4(0.05,r-depth,z+0.1,0.04), Vector4(0.07,r-depth-0.09,z-0.09,0.005)], BLOOD, BONE, 0.85, 8, 0, turn)
	t.attach(head)
	head.add_child(_heart)
	t.grow([Vector4(0,0,-2.38,0.14), Vector4(0,0,-1.43,0.75), Vector4(0,0,-0.66,0.84), Vector4(0,0,-0.23,0.75), Vector4(0,0,0.08,0.56), Vector4(0,0,0.22,0.32), Vector4(0,0,0.14,0.01)], BLOOD, Color("ffae75"), 0.92, 26, 1.0)
	for i in 9:
		var turn := Basis(Vector3.BACK, i * TAU / 9)
		t.grow([Vector4(0,0.86,-1.6,0.15), Vector4(0,0.79,-0.49,0.14), Vector4(0.12,0.67,-0.02,0.08), Vector4(0.09,0.19,0.23,0.03)], BLOOD, MEAT, 1, 7, 0.44, turn)
	t.attach(_heart)
	t.grow([Vector4(0,-0.21,-1.58,0.19), Vector4(0,0.05,-0.87,0.83), Vector4(0,0,0.08,1.18), Vector4(0,0,0.68,0.91), Vector4(0,-0.26,1.32,0.77), Vector4(0,-0.61,1.59,0.28), Vector4(0,-0.65,1.71,0.02)], BLOOD, MEAT, 0.62, 22)
	for i in range(-2,3):
		var x := i * 0.32
		var length := 1.87 - 0.48 * absf(i)
		t.grow([Vector4(x,0.26,-1.28,0.16), Vector4(x,0.49,-0.61,0.21), Vector4(x,0.65,0.14,0.17), Vector4(x,0.45,0.84,0.13), Vector4(x,0.08,1.32,0.04)], FAT, BLOOD, 0.62, 9)
		t.grow([Vector4(x,-0.16,0.91,0.19), Vector4(x,-0.46,1.35,0.21), Vector4(x,-0.68,1.59,0.16), Vector4(x*0.86,-length*0.79,1.88,0.1), Vector4(x*0.61,-length,1.75,0.043), Vector4(x*0.4,-length-0.14,1.46,0.006)], MEAT, BONE, 0.85, 12)
	var jaw := t.finish()
	for i in 7:
		var hinge := Node3D.new()
		hinge.basis = Basis(Vector3.BACK, TAU * i / 7)
		hinge.position = hinge.basis.y * 2.34
		head.add_child(hinge)
		var blade := Node3D.new()
		hinge.add_child(blade)
		_jaws.append(blade)
		t.attach(blade, jaw)

func stain(point: Vector3, progress: float) -> void:
	_pool.visible = progress >= 0.0 and progress < 1.8
	if _pool.visible:
		_pool.position = point + Vector3.UP * 0.045
		_blood.set_shader_parameter("progress", progress)
		_warning.light_energy = (0.8 + 4.0 * progress * progress) * (1.0 - smoothstep(1.0, 1.14, progress))

func pose(time: float, center: Vector3, facing: Vector3, gape: float, charge: float, down: float) -> void:
	head.position = center
	var frame := Basis.looking_at(facing, Vector3.UP, true) * Basis(Vector3.BACK, 0.14 * sin(time * 1.82))
	head.basis = frame.scaled(Vector3(1.0 + down * 0.06, 1.0 - down * 0.26, 1))
	for i in _jaws.size():
		_jaws[i].rotation.x = 0.13 - 0.97 * gape + 0.08 * sin(time * 4.1 + i * 2.86)
	var pulse := sin(time * 5.5) + 0.44 * sin(time * 11.0)
	_heart.scale = Vector3.ONE * (1.0 + 0.062 * pulse + charge * 0.12)
	_light.light_energy = 1.65 + charge * 4.3 + pulse * 0.29
	skin.set_shader_parameter("charge", charge)
	_curve(time, center, facing, down)
	for i in SPANS:
		var axis := spine[i + 1].direction_to(spine[i])
		frame = Basis(Quaternion(frame.z, axis)) * frame
		if i < 2:
			continue
		var bend := 0.19 * sin(time * 2.8 - i * 0.57) + i * 0.11
		var girth := (1.14 - pow((i + 0.5) / SPANS, 4.0)) * (1.0 + 0.062 * sin(time * 4.8 - i * 0.88))
		var pose_basis := frame * Basis(Vector3.BACK, bend) * Basis.from_scale(Vector3(girth, girth, 1))
		_body.set_instance_transform(i - 2, Transform3D(pose_basis, (spine[i] + spine[i + 1]) * 0.5))

func _curve(time: float, center: Vector3, facing: Vector3, down: float) -> void:
	var rise := smoothstep(0.2, 2.24, time)
	var sway := 2.2 * sin(time * 1.15)
	var arch := Vector3(-11 + sway, -5 + 15 * rise - 4 * down, -26)
	var sink := Vector3(-23, -3 + sway, -9)
	var flank := Vector3(-22, 6 - sway, 12)
	var back := Vector3(1, 3 + sway, 23)
	var span := maxf(8.0, center.distance_to(arch) * 0.43)
	spine[0] = center
	var n := _bend(1, center, center - facing * span, arch + Vector3(12, 9 * rise, -2), arch)
	n = _bend(n, arch, arch + Vector3(-12, -9 * rise, 2), sink + Vector3(0, -4, -8), sink)
	n = _bend(n, sink, sink + Vector3(0, 4, 8), flank + Vector3(-2, 3, -9), flank)
	n = _bend(n, flank, flank + Vector3(2, -3, 9), back + Vector3(-9, -4, 0), back)
	_bend(n, back, back + Vector3(9, 4, 0), Vector3(24, 10, 23), Vector3(23, -4, -10))

func _bend(n: int, start: Vector3, a: Vector3, b: Vector3, end: Vector3) -> int:
	var prev := start
	for i in range(1, 41):
		if n > SPANS:
			break
		var point := start.bezier_interpolate(a, b, end, i / 40.0)
		while n <= SPANS and point.distance_squared_to(spine[n - 1]) >= STEP * STEP:
			var ray := prev.direction_to(point)
			var offset := spine[n - 1] - prev
			var along := ray.dot(offset)
			var reach := sqrt(maxf(0, STEP * STEP - offset.length_squared() + along * along))
			spine[n] = prev + ray * (along + reach)
			n += 1
		prev = point
	return n
