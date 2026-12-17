extends Node3D

class Carving extends "res://worm_tissue.gd":
	const COAT := Color("876c51")
	const MANE := Color("392c28")
	const ASH := Color("b59a79")
	const LIP := Color("231617")
	const GUM := Color("863333")
	const BONE := Color("ffe8bd")
	const WET := 0.17
	var torso: ArrayMesh
	var brush: ArrayMesh
	var skull: ArrayMesh
	var jaw: ArrayMesh
	var saliva: ArrayMesh
	var shoulder: ArrayMesh
	var haunch: ArrayMesh
	var forearm: ArrayMesh
	var hock: ArrayMesh
	var paw: ArrayMesh

	func _init() -> void:
		super()
		var grain: Texture2D = material.get_shader_parameter("grain")
		material.shader = preload("res://crag_maw.gdshader")
		material.set_shader_parameter("grain", grain)
		_back()
		_face()
		_mouth()
		_legs()

	func _lock_of_hair(root: Vector3, sweep: Vector3, width: float, color: Color) -> void:
		var mid := root + sweep * 0.48 + Vector3(signf(root.x) * width * 0.49, width * 0.56, 0)
		var end := root + sweep
		grow([Vector4(root.x,root.y,root.z,width), Vector4(mid.x,mid.y,mid.z,width * 0.73), Vector4(end.x,end.y,end.z,0.002)], color, color.lightened(0.13), 0.65, 5)

	func _back() -> void:
		grow([
			Vector4(0,-0.21,-1.89,0.025), Vector4(0,-0.13,-1.74,0.41), Vector4(0,-0.07,-1.47,0.59),
			Vector4(0,-0.05,-1.14,0.62), Vector4(0,-0.02,-0.73,0.53), Vector4(0,-0.02,-0.4,0.55),
			Vector4(0,-0.02,0.08,0.71), Vector4(0,0.04,0.49,0.8), Vector4(0,0.12,0.92,0.84),
			Vector4(0,0.11,1.21,0.77), Vector4(0,0.07,1.52,0.61), Vector4(0,0,1.91,0.42), Vector4(0,0,2.1,0.01)
		], COAT, MANE, 1.1, 32)
		var rng := RandomNumberGenerator.new()
		rng.seed = 4193
		for i in 155:
			var a := rng.randf_range(-2.78, 2.78)
			var z := rng.randf_range(0.27, 1.57)
			var mantle := 1.0 - absf(z - 0.91)
			var root := Vector3(sin(a) * 0.66, 0.08 + cos(a) * 0.74, z) * Vector3(0.64 + mantle * 0.36, 0.64 + mantle * 0.36, 1)
			var sweep := Vector3(0.37 * sin(a), 0.43 * cos(a) - 0.31 * absf(sin(a)), -0.46) * rng.randf_range(0.68, 1.28)
			_lock_of_hair(root, sweep, rng.randf_range(0.065, 0.15), MANE.lerp(COAT, rng.randf() * 0.87))
		for i in 26:
			var z := i * 0.076 - 0.98
			var root := Vector3(sin(i * 5.2) * 0.11, 0.55 + 0.24 * z, z)
			_lock_of_hair(root, Vector3(root.x, rng.randf_range(0.22, 0.45), -0.49), 0.125, MANE)
		torso = finish()
		grow([Vector4(0,0,0.17,0.15), Vector4(0,-0.05,-0.24,0.18), Vector4(0.04,-0.32,-0.57,0.14), Vector4(0.13,-0.62,-0.83,0.19), Vector4(0.19,-0.76,-1.09,0.13), Vector4(0.18,-0.69,-1.35,0.004)], COAT, MANE, 1, 12)
		for i in 21:
			var root := Vector3(0.1, -0.51 + 0.12 * sin(i * 1.47), -0.73)
			_lock_of_hair(root, Vector3(0.23 * cos(i * 2.7), -0.36 + 0.2 * sin(i), -0.46 - 0.15 * cos(i)), 0.093, MANE)
		brush = finish()

	func _face() -> void:
		grow([
			Vector4(0,0,-0.63,0.08), Vector4(0,0.09,-0.32,0.5), Vector4(0,0.12,0.03,0.61),
			Vector4(0,0.14,0.32,0.59), Vector4(0,0.14,0.51,0.49), Vector4(0,0.155,0.68,0.36),
			Vector4(0,0.16,0.91,0.29), Vector4(0,0.13,1.13,0.28), Vector4(0,0.1,1.29,0.19), Vector4(0,0.1,1.32,0.01)
		], MANE, ASH, 0.95, 28)
		grow([Vector4(0,0.11,1.12,0.12), Vector4(0,0.14,1.28,0.236), Vector4(0,0.14,1.39,0.195), Vector4(0,0.1,1.43,0.056), Vector4(0,0.08,1.435,0.003)], MANE, LIP, 0.63, 16, WET)
		for side: float in [-1.0, 1.0]:
			var ear := 0.82 + side * 0.064
			grow([Vector4(side*0.34,0.32,0.01,0.12), Vector4(side*0.49,0.54,0.02,0.207), Vector4(side*0.61,ear-0.09,-0.06,0.145), Vector4(side*0.64,ear,-0.13,0.071), Vector4(side*0.62,ear+0.035,-0.17,0.004)], MANE, COAT, 0.53, 12)
			grow([Vector4(side*0.46,0.46,0.108,0.01), Vector4(side*0.52,0.57,0.111,0.128), Vector4(side*0.61,ear-0.065,0.018,0.086), Vector4(side*0.64,ear-0.01,-0.058,0.006)], LIP, Color("733f31"), 0.31, 10)
			for i in 18:
				var a := i * 1.6 / 17.0 - 0.9
				var cheek := Vector3(side * 0.47 * cos(a), 0.1 + sin(a) * 0.47, 0.22 + 0.15 * cos(i * 4.12))
				_lock_of_hair(cheek, Vector3(side * (0.32 + 0.087 * sin(i)), -0.28 + 0.36 * sin(a), -0.42), 0.13, COAT.lerp(ASH, 0.35 + sin(i) * 0.32))
			_eye(side)
			grow([Vector4(side*0.17,0,0.48,0.13), Vector4(side*0.225,0.044,0.81,0.157), Vector4(side*0.207,0.033,1.081,0.183), Vector4(side*0.144,0.01,1.252,0.141), Vector4(side*0.08,0,1.32,0.025)], COAT, ASH, 1.08, 14)
			grow([Vector4(side*0.124,0.15,1.34,0.042), Vector4(side*0.123,0.152,1.41,0.067), Vector4(side*0.104,0.13,1.44,0.006)], Color("070405"), Color("0c0708"), 0.65, 10, WET)
			for i in 3:
				var z := 0.76 + 0.117 * i
				grow([Vector4(side*0.04,0.445-i*0.014,z-0.044,0.005), Vector4(side*0.167,0.378-i*0.012,z,0.042), Vector4(side*0.26,0.26,z+0.04,0.037), Vector4(side*0.31,0.096,z+0.07,0.006)], COAT, MANE, 0.86, 7)
		for i in 3:
			var z := 0.894 + 0.088 * i
			grow([Vector4(0.177,0.364,z,0.003), Vector4(0.271,0.269,z+0.051,0.018), Vector4(0.347,0.162,z+0.089,0.028), Vector4(0.372,0.065,z+0.124,0.017), Vector4(0.336,-0.066,z+0.147,0.004)], Color("c29577"), GUM, 0.6, 6, WET)

	func _eye(s: float) -> void:
		grow([Vector4(s*0.35,0.286,0.435,0.165), Vector4(s*0.335,0.285,0.641,0.15), Vector4(s*0.302,0.259,0.735,0.071), Vector4(s*0.285,0.252,0.74,0.003)], MANE, LIP, 0.66, 12)
		grow([Vector4(s*0.355,0.274,0.626,0.066), Vector4(s*0.336,0.274,0.728,0.085), Vector4(s*0.321,0.262,0.76,0.047), Vector4(s*0.318,0.26,0.763,0.002)], Color("a34c1e"), Color("ffdc76"), 0.57, 14, 1.0)
		grow([Vector4(s*0.315,0.262,0.732,0.012), Vector4(s*0.315,0.261,0.766,0.022), Vector4(s*0.314,0.261,0.77,0.003)], LIP, Color("090509"), 1.56, 9, WET)
		grow([Vector4(s*0.34,0.277,0.752,0.013), Vector4(s*0.34,0.277,0.773,0.012), Vector4(s*0.34,0.277,0.775,0.002)], BONE, Color.WHITE, 0.88, 6, 1.0)
		grow([Vector4(s*0.54,0.298,0.204,0.104), Vector4(s*0.455,0.404,0.492,0.138), Vector4(s*0.35,0.386,0.645,0.108), Vector4(s*0.245,0.313,0.736,0.075), Vector4(s*0.13,0.283,0.826,0.012)], COAT, MANE, 0.87, 12)

	func _tooth(root: Vector3, length: float, width: float, hook: float) -> void:
		var x := root.x
		var y := root.y
		var z := root.z
		grow([Vector4(x,y,z,width*0.81), Vector4(x*1.03,y+length*0.16,z+width*0.27,width), Vector4(x*1.05,y+length*0.36,z+width*0.28,width*0.87), Vector4(x*1.08,y+length*0.69,z-hook*0.24,width*0.53), Vector4(x*1.065,y+length*0.88,z-hook*0.59,width*0.26), Vector4(x*1.03,y+length,z-hook,0.002)], Color("b38059"), BONE, 1.23, 9, WET)

	func _mouth() -> void:
		grow([Vector4(0,-0.11,0.24,0.31), Vector4(0,-0.088,0.6,0.319), Vector4(0,-0.083,1.11,0.329), Vector4(0,-0.072,1.27,0.21), Vector4(0,-0.046,1.308,0.003)], LIP, GUM, 0.34, 18, WET)
		for side: float in [-1.0, 1.0]:
			grow([Vector4(side*0.27,-0.184,0.31,0.072), Vector4(side*0.325,-0.123,0.635,0.061), Vector4(side*0.331,-0.075,0.978,0.069), Vector4(side*0.277,-0.086,1.158,0.084), Vector4(side*0.084,-0.079,1.284,0.035)], LIP, GUM, 0.86, 10, WET)
			_tooth(Vector3(side * 0.303, -0.056, 1.076), -0.71 + side * 0.041, 0.096, 0.17)
			for i in 5:
				_tooth(Vector3(side*0.277,-0.127,0.488+i*0.105), -0.158 + 0.034 * sin(i*4.4), 0.053, 0.061)
		for i in range(-3,4):
			_tooth(Vector3(i*0.061,-0.119,1.23-i*i*0.006), -0.153 + 0.022 * cos(i*3.1), 0.036, 0.021)
		skull = finish()
		grow([Vector4(0,0,-0.335,0.012), Vector4(0,-0.025,-0.07,0.4), Vector4(0,-0.112,0.174,0.373), Vector4(0,-0.156,0.475,0.29), Vector4(0,-0.168,0.805,0.271), Vector4(0,-0.143,0.979,0.229), Vector4(0,-0.112,1.046,0.011)], MANE, Color("58312b"), 0.56, 18)
		grow([Vector4(0,0.025,0,0.23), Vector4(0,-0.018,0.37,0.256), Vector4(0,-0.028,0.82,0.246), Vector4(0,-0.04,0.994,0.12), Vector4(0,-0.04,1.004,0.007)], LIP, GUM, 0.29, 16, WET)
		grow([Vector4(0,0.034,0.026,0.12), Vector4(0,0.064,0.27,0.211), Vector4(-0.02,0.057,0.56,0.181), Vector4(-0.027,0.042,0.781,0.105), Vector4(-0.035,0.015,0.848,0.009)], Color("491219"), Color("b55552"), 0.41, 12, WET)
		for side: float in [-1.0, 1.0]:
			_tooth(Vector3(side*0.19,-0.064,0.865), 0.278, 0.055, 0.036)
			for i in 5:
				_tooth(Vector3(side*0.222,-0.039,0.241+0.117*i), 0.14 + 0.033 * sin(i*3.5), 0.043, 0.03)
		jaw = finish()
		grow([Vector4(0,0,0,0.021), Vector4(0,-0.15,0,0.008), Vector4(0.005,-0.55,-0.016,0.005), Vector4(0,-0.86,-0.012,0.007), Vector4(0,-1,0,0.023)], Color("b0a191"), Color("e4d8c6"), 1, 6, WET)
		saliva = finish()

	func _legs() -> void:
		grow([Vector4(0,0.54,-0.22,0.007), Vector4(0,0.31,-0.14,0.271), Vector4(0,-0.06,0,0.367), Vector4(0,-0.38,0.07,0.336), Vector4(0,-0.76,0,0.24), Vector4(0,-1,-0.03,0.196), Vector4(0,-1.168,0,0.013)], COAT, MANE, 1.27, 16)
		shoulder = finish()
		grow([Vector4(0,0.52,0,0.01), Vector4(0,0.28,0,0.296), Vector4(0,-0.13,-0.046,0.345), Vector4(0,-0.54,-0.06,0.281), Vector4(0,-0.88,0,0.223), Vector4(0,-1.17,0,0.032)], COAT, MANE, 1.48, 16)
		haunch = finish()
		for rear in [false, true]:
			var bend := -0.267 if rear else -0.054
			grow([Vector4(0,0.17,0,0.024), Vector4(0,0,0,0.189), Vector4(0,-0.245,bend*0.76,0.185), Vector4(0,-0.42,bend,0.151), Vector4(0,-0.74,bend*0.5,0.115), Vector4(0,-0.942,0,0.155), Vector4(0,-1.03,0,0.124)], MANE, Color("483832"), 1.17, 12)
			if rear:
				hock = finish()
			else:
				forearm = finish()
		grow([Vector4(0,-0.041,-0.19,0.013), Vector4(0,-0.018,-0.119,0.165), Vector4(0,-0.016,0.043,0.221), Vector4(0,-0.037,0.202,0.235), Vector4(0,-0.05,0.298,0.014)], MANE, LIP, 0.67, 14)
		for i in 4:
			var x := (i - 1.5) * 0.133
			var z := 0.375 - absf(x) * 0.45
			grow([Vector4(x*0.64,-0.056,0.075,0.069), Vector4(x,-0.073,z-0.09,0.097), Vector4(x,-0.083,z,0.079), Vector4(x,-0.084,z+0.044,0.011)], MANE, Color("544139"), 1.14, 9)
			grow([Vector4(x,-0.074,z,0.042), Vector4(x,-0.063,z+0.07,0.037), Vector4(x,-0.091,z+0.134,0.019), Vector4(x,-0.169,z+0.166,0.002)], LIP, Color("bb996a"), 1.36, 8, WET)
		paw = finish()

class Leg:
	var upper := MeshInstance3D.new()
	var lower := MeshInstance3D.new()
	var paw := MeshInstance3D.new()
	var rear: bool
	var side: float

	func _init(host: Node3D, shape: Carving, hind: bool, sign_x: float) -> void:
		rear = hind
		side = sign_x
		upper.mesh = shape.haunch if rear else shape.shoulder
		lower.mesh = shape.hock if rear else shape.forearm
		paw.mesh = shape.paw
		host.add_child(upper)
		host.add_child(lower)
		host.add_child(paw)

static var _shape: Carving
var _body := MeshInstance3D.new()
var _head := MeshInstance3D.new()
var _jaw := MeshInstance3D.new()
var _tail := MeshInstance3D.new()
var _legs: Array[Leg] = []
var _drool: Array[MeshInstance3D] = []

func _init() -> void:
	if not _shape:
		_shape = Carving.new()
	_body.mesh = _shape.torso
	_head.mesh = _shape.skull
	_jaw.mesh = _shape.jaw
	_tail.mesh = _shape.brush
	_tail.position = Vector3(0,-0.035,-1.63)
	_jaw.position = Vector3(0,-0.169,0.263)
	add_child(_body)
	_body.add_child(_head)
	_body.add_child(_tail)
	_head.add_child(_jaw)
	for side: float in [-1.0, 1.0]:
		_legs.append(Leg.new(self, _shape, false, side))
		_legs.append(Leg.new(self, _shape, true, side))
		var strand := MeshInstance3D.new()
		strand.mesh = _shape.saliva
		_head.add_child(strand)
		_drool.append(strand)
	pose(0.0, 0.0, 0.0, 0.0)

func offer(shot, hit: Callable) -> void:
	shot.offer(_head.to_global(Vector3(0,0,0.46)),0.69,hit)
	shot.offer(_body.to_global(Vector3(0,0,0.96)),0.94,hit)
	shot.offer(_body.to_global(Vector3(0,0,-0.12)),0.74,hit)
	shot.offer(_body.to_global(Vector3(0,0,-1.19)),0.72,hit)

func _span(part: MeshInstance3D, start: Vector3, end: Vector3) -> void:
	var up := start - end
	var front := Vector3.RIGHT.cross(up).normalized()
	part.transform = Transform3D(Basis(up.cross(front).normalized(), up, front), start)

func _step(leg: Leg, cycle: float, run: float, bite: float, recoil: float, fall: float) -> void:
	var rear := leg.rear
	var s := leg.side
	var z := -1.17 if rear else 0.97
	var phase := cycle + (PI if s < 0 else 0.0) + (2.88 if rear else 0.0)
	var lift := maxf(-sin(phase), 0.0)
	var anchor := _body.transform * Vector3(s * (0.37 if rear else 0.47), -0.06 if rear else 0.18, z)
	var push := 0.12 * bite if rear else (0.41 + s * 0.14) * bite
	var pull := (0.43 if rear else 0.23 - s * 0.24) * recoil
	var foot := Vector3(s * (0.46 if rear else 0.56), 0.188, z + s * 0.137 + push - pull)
	foot.z += run * 0.82 * cos(phase)
	foot.y += run * lift * lift * 0.41 + maxf(0.0, s) * recoil * (0.074 if rear else 0.34)
	foot.x += 1.33*fall
	foot.y += (s+1.0)*0.27*fall
	var delta := foot - anchor
	var flex := sqrt(maxf(0.031, (0.66 if rear else 0.83) - 0.25 * delta.length_squared()))
	var knee := anchor.lerp(foot, 0.5) + Vector3(0,delta.z,-delta.y).normalized() * flex * (1.0 if rear else -1.0)
	_span(leg.upper, anchor, knee)
	_span(leg.lower, knee, foot)
	leg.paw.position = foot
	leg.paw.rotation = Vector3(run * lift * 0.58 + recoil * 0.14, s * 0.115, 0)

func pose(time: float, speed: float, bite: float, recoil: float, fall := 0.0) -> void:
	var breath := sin(time * 2.64 + 0.23 * sin(time * 3.2))
	var cycle := time * 8.3
	var run := speed * (1.0 - 0.68 * recoil)
	var sway := sin(cycle) * run
	var bob := cos(2.0 * cycle) * run
	_body.position = Vector3(0.063 * sway - 0.16 * recoil, 1.69 + 0.035 * breath + 0.074 * bob - 0.05 * bite, 0.348 * bite - 0.52 * recoil)
	_body.rotation = Vector3(0.123 * bite - 0.109 * recoil + 0.025 * bob, 0.053 * sway, 0.046 * sway + 0.15 * recoil)
	_body.rotation.z += 1.43*fall
	_body.position.y -= 0.91*fall
	_body.scale.x = 1.0 + 0.023 * breath
	_tail.rotation = Vector3(0.26 * run + 0.12 * sin(time * 2.17) - 0.26 * recoil, sin(time * 2.11) * 0.29 - 0.26 * sway, 0)
	var scan := (0.147 * sin(time * 1.25) + 0.056 * cos(time * 3.8)) * (1.0 - bite)
	_head.position = Vector3(-0.041 * sway, 0.026 * breath - 0.067 * run - 0.085 * bite + 0.13 * recoil, 1.612 + 0.318 * bite - 0.16 * recoil)
	_head.rotation = Vector3(0.106 + 0.034 * breath - 0.04 * bob - 0.142 * bite - 0.39 * recoil, scan - 0.27 * recoil, 0.041 * sin(time * 2.33) + 0.21 * recoil)
	_jaw.rotation.x = 0.176 + 0.04 * breath + 0.082 * run + 0.754 * bite + 0.23 * recoil
	for i in _drool.size():
		var s := float(i * 2 - 1)
		var z := 0.764 + 0.116 * s
		_span(_drool[i], Vector3(s * 0.298,-0.124,z), _jaw.transform * Vector3(s * 0.24,-0.042,z - 0.252))
	for leg in _legs:
		_step(leg, cycle, run, bite, recoil, fall)
