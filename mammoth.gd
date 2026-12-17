extends Node3D

enum { BODY, HEAD, JAW, TAIL, EAR, LEG = 6, TRUNK = 18 }
const SNOUT := [
	Vector4(0,3.69,3.05,0.42), Vector4(0,3.13,3.5,0.374), Vector4(0,2.52,3.72,0.299),
	Vector4(0,1.9,3.66,0.243), Vector4(0,1.28,3.58,0.203), Vector4(0,0.7,3.68,0.166),
	Vector4(0,0.39,4.01,0.14), Vector4(0,0.43,4.39,0.122), Vector4(0,0.73,4.55,0.109),
	Vector4(0,0.96,4.46,0.119)
]
const HIP := Vector3(0,3,-1.54)
const NECK := Vector3(0,3.54,1.95)
const FOLD := [0.26,0.39,0.43,0.32,0.03,-0.22,-0.45,-0.54,-0.33,0.0]

static var _mesh: ArrayMesh
var shoulder := Transform3D.IDENTITY
var _rig := Skeleton3D.new()

func _init() -> void:
	if not _mesh:
		_mesh = Pelt.new().sculpt()
	var skin := Skin.new()
	for i in TRUNK + SNOUT.size():
		_rig.add_bone("Joint%d" % i)
		skin.add_bind(i, Transform3D.IDENTITY)
	var animal := MeshInstance3D.new()
	animal.mesh = _mesh
	animal.skin = skin
	animal.extra_cull_margin = 3.0
	add_child(_rig)
	_rig.add_child(animal)
	pose(0.0,0.0,0.0,0.0)

func offer(shot, hit: Callable) -> void:
	var torso := global_transform*shoulder
	shot.offer(torso*Vector3(0,3.15,0.92),1.53,hit)
	shot.offer(torso*Vector3(0,3.0,-1.21),1.41,hit)
	shot.offer(global_transform*_rig.get_bone_pose(HEAD)*Vector3(0,3.72,2.4),1.05,hit)
	for i in 4:
		var hip := Pelt.hip(i)
		shot.offer(global_transform*_rig.get_bone_pose(LEG+3*i)*Vector3(hip.x,1.68,hip.z),0.66,hit)
	for i in [2,4,6]:
		var part: Vector4 = SNOUT[i]
		shot.offer(global_transform*_rig.get_bone_pose(TRUNK+i)*Vector3(part.x,part.y,part.z),part.w+0.17,hit)

func _pivot(at: Vector3, turn: Basis) -> Transform3D:
	return Transform3D(turn, at - turn * at)

func _limb(id: int, joint: Vector3, length: float, start: Vector3, end: Vector3) -> void:
	var axis := end - start
	var turn := Basis(Quaternion(Vector3.DOWN,axis.normalized()))
	turn.y = -axis / length
	_rig.set_bone_pose(id, Transform3D(turn,start - turn * joint))

func _step(i: int, phase: float, speed: float, rise: float, fold: float) -> void:
	var fore := i < 2
	var stride := phase + PI * (i % 2) + (0.0 if fore else 1.97)
	var swing := maxf(cos(stride),0.0) * speed
	var hip := Pelt.hip(i)
	var knee := Vector3(hip.x,1.15 if fore else 1.41,hip.z)
	var foot := Vector3(hip.x,0.24,hip.z)
	var start := shoulder * hip
	var plant := foot + Vector3(0.0,0.39 * swing + 0.79 * rise,0.84 * sin(stride) * speed + 0.26 * rise)
	var joint := start.lerp(plant,(hip.y-knee.y)/(hip.y-foot.y))
	joint.z += swing * (0.29 if fore else 0.39) + rise * 0.38
	plant += Vector3(0.15 * hip.x,0.115,0.26 if fore else -0.04) * fold
	joint = joint.lerp(Vector3(plant.x,0.42,start.z + (1.34 if fore else 1.12)),fold)
	var id := LEG + i * 3
	_limb(id,hip,hip.y-knee.y,start,joint)
	_limb(id+1,knee,knee.y-foot.y,joint,plant)
	var ankle := Basis(Vector3.RIGHT,0.25 * swing - 1.05 * fold)
	_rig.set_bone_pose(id+2,Transform3D(ankle,plant - ankle * foot))

func pose(time: float, speed: float, alarm: float, fall: float) -> void:
	var front := smoothstep(0.0,0.78,fall)
	var hind := smoothstep(0.32,1.0,fall)
	var alive := 1.0 - front
	var stride := speed * alive
	var phase := time * 5.86
	var breath := sin(time * 1.56) * (1.0 - hind)
	var cry := alarm * alive
	var toss := 0.5 + 0.5 * sin(time * 3.38)
	var rise := cry * toss * toss
	var pitch := asin((1.53 * front - 1.48 * hind) / 2.83) - 0.236 * rise + 0.024 * stride * cos(phase * 2.0)
	var sway := 0.038 * stride * sin(phase) - 0.14 * hind
	shoulder = _pivot(HIP,Basis.from_euler(Vector3(pitch,0,sway)))
	shoulder.origin += Vector3(0.073 * stride * sin(phase),0.039 * breath - 1.48 * hind + 0.06 * stride * sin(phase * 2.0),-0.34 * rise)
	_rig.set_bone_pose(BODY,shoulder)
	for i in 4:
		_step(i,phase,stride,rise if i < 2 else 0.0,front if i < 2 else hind)
	var nod := 0.024 * breath + 0.048 * stride * sin(phase * 2.0 - 0.68) + cry * (0.12 - 0.56 * toss) - front * (pitch + 0.041)
	var turn := 0.052 * sin(time * 0.93) * alive + cry * 0.29 * cos(time * 3.38) + 0.21 * hind
	var skull := shoulder * _pivot(NECK,Basis.from_euler(Vector3(nod,turn,0.09 * hind)))
	_rig.set_bone_pose(HEAD,skull)
	_rig.set_bone_pose(JAW,skull * _pivot(Vector3(0,2.92,2.05),Basis(Vector3.RIGHT,0.41 * cry + 0.12 * front)))
	for i in 2:
		var side := i * 2 - 1
		var flare := 0.065 * alive * sin(time * 3.9 + i) + 0.48 * cry - 0.08 * front
		_rig.set_bone_pose(EAR+i,skull * _pivot(Vector3(side * 0.78,4.1,2.5),Basis(Vector3.BACK,side * flare)))
	var flick := alive * (0.47 * sin(time * 1.9) + 0.12 * cos(phase))
	_rig.set_bone_pose(TAIL,shoulder * _pivot(Vector3(0,3.38,-2.61),Basis.from_euler(Vector3(0.38 * stride + 0.47 * hind,0,flick))))
	var curl := skull
	for i in SNOUT.size():
		var p: Vector4 = SNOUT[i]
		var lift := cry * (0.085 + 0.21 * toss) * (1.0 if i < 6 else -0.39)
		var wave := 0.048 * sin(time * 2.8 - i * 0.67) * alive + 0.042 * stride * sin(phase - 0.82 * i)
		var twist := 0.038 * alive * cos(time * 2.19 - i * 0.58) + 0.055 * front
		curl *= _pivot(Vector3(p.x,p.y,p.z),Basis.from_euler(Vector3(wave - lift - FOLD[i] * front,0,twist)))
		_rig.set_bone_pose(TRUNK+i,curl)

class Pelt extends SurfaceTool:
	static func hip(i: int) -> Vector3:
		return Vector3(0.76 * (2 * (i % 2) - 1),2.74,1.29 if i < 2 else HIP.z)

	enum { ROUND, BARREL, SKULL, SHANK, NOSE }
	const MANE := Color("8e5c40")
	const WOOL := Color("633d2c")
	const SHADE := Color("382321")
	const HIDE := Color("66504a80")
	const FOLD_SKIN := Color("35262580")
	const HORN := Color("88746540")
	const IVORY := Color("f0deba40")
	const EYE := Color("140d0b00")
	var _rng := RandomNumberGenerator.new()
	var _count := 0
	var _bones := PackedInt32Array([0,0,0,0])
	var _weights := PackedFloat32Array([1,0,0,0])

	func _bind(a: int, b := 0, blend := 0.0) -> void:
		_bones[0] = a
		_bones[1] = b
		_weights[0] = 1.0 - blend
		_weights[1] = blend
		set_bones(_bones)
		set_weights(_weights)

	func _vertex(p: Vector3, n: Vector3, tint: Color, uv: Vector2) -> void:
		set_normal(n)
		set_color(tint)
		set_uv(uv)
		add_vertex(p)
		_count += 1

	func _triangle(a: int, b: int, c: int) -> void:
		add_index(a)
		add_index(b)
		add_index(c)

	func _lock(p: Vector3, n: Vector3, tint: Color, length: float, uv: Vector2) -> void:
		var drift := Vector3(0,0,_rng.randf_range(-0.43,0.08) - 0.68 * maxf(n.y,0.0))
		var comb := (Vector3.DOWN + n * (0.21 + maxf(n.y,0.0)) + drift).normalized()
		var across := n.cross(comb).normalized()
		var width := across * _rng.randf_range(0.036,0.103)
		var reach := length * _rng.randf_range(0.54,1.16)
		var bend := comb * reach + width * _rng.randf_range(-0.67,0.67)
		var root := p - n * 0.053 + bend * _rng.randf_range(-0.21,0.1) + width * _rng.randf_range(-0.64,0.64)
		var mid := root + bend * 0.53 + n * 0.082
		var end := root + bend + n * 0.081 + Vector3.DOWN * 0.066
		var k := _count
		var dye := tint * _rng.randf_range(0.72,1.32)
		dye.a = 1.0
		var shade := dye.lerp(SHADE,0.48)
		var tip := dye.lerp(MANE,0.22)
		_vertex(root-width,n,shade,uv-Vector2(0.07,0))
		_vertex(root+width,n,shade,uv+Vector2(0.07,0))
		_vertex(mid-width*0.68,(n-across*0.23).normalized(),dye,uv-Vector2(0.047,reach*0.53))
		_vertex(mid+width*0.55,(n+across*0.23).normalized(),dye,uv+Vector2(0.041,-reach*0.53))
		_vertex(end,n,tip,uv-Vector2(0,reach))
		_triangle(k,k+1,k+2)
		_triangle(k+2,k+1,k+3)
		_triangle(k+2,k+3,k+4)

	func _leg_weights(bone: int, y: float) -> void:
		var knee := 1.15 if bone < LEG+6 else 1.41
		if y > 2.1:
			_bind(bone,BODY,smoothstep(2.16,3.12,y))
		elif y > 0.67:
			_bind(bone+1,bone,smoothstep(knee-0.34,knee+0.34,y))
		else:
			_bind(bone+2,bone+1,smoothstep(0.22,0.57,y))

	func _loft(path: Array, bone: int, base: Color, tip: Color, sides := 16, steps := 2, shape := ROUND, origin := Vector3.ZERO, width := 1.0) -> void:
		var right := Vector3.RIGHT
		var prior := PackedInt32Array()
		var row := PackedInt32Array()
		prior.resize(sides)
		row.resize(sides)
		var rings := (path.size()-1) * steps
		_bind(bone)
		for j in rings+1:
			var t := float(j) / steps
			var k := mini(floori(t),path.size()-2)
			var a: Vector4 = path[k]
			var b: Vector4 = path[k+1]
			var q := a.cubic_interpolate(b,path[maxi(k-1,0)],path[mini(k+2,path.size()-1)],t-k)
			var axis := Vector3(b.x-a.x,b.y-a.y,b.z-a.z)
			var center := Vector3(q.x,q.y,q.z)
			var radius := Vector2(width * q.w,q.w)
			var slope := Vector2.ONE * (b.w-a.w) / axis.length()
			if shape == BARREL or shape == SKULL or shape == SHANK:
				center = Vector3(0,q.y,q.x) if shape == BARREL else Vector3(0,q.x,q.y)
				axis = Vector3.BACK if shape == BARREL else Vector3.DOWN
				radius = Vector2(q.z,q.w)
				slope = Vector2(b.z-a.z,b.w-a.w) / absf(b.x-a.x)
				if shape == SHANK:
					_leg_weights(bone,q.x)
			elif shape == NOSE:
				_bind(bone+k,bone+k+1,t-k)
				radius *= 1.0 + 0.046 * cos(t * 27.1)
			axis = axis.normalized()
			var up := axis.cross(right).normalized()
			right = up.cross(axis)
			var tint := base.lerp(tip,float(j)/rings)
			for i in sides:
				var angle := TAU * i / sides
				var x := cos(angle)
				var y := sin(angle)
				var flute := 0.023 * sin(5.0*angle+t*1.6) + 0.014 * cos(9.0*angle-t)
				var r := radius.max(Vector2(0.001,0.001)) * (1.0 + flute * tint.a)
				var p := origin + center + right * (x*r.x) + up * (y*r.y)
				var n := (right*x + up*y - axis * (x*x*slope.x + y*y*slope.y)).normalized()
				var dye := tint * (0.93 + 0.19*n.y + flute*2.6)
				dye.a = tint.a
				var uv := Vector2(p.z + 0.76*p.x,p.y)
				var shag := 0.0
				if shape == BARREL:
					shag = 0.55 - 0.29*n.y
				elif shape == SHANK and q.x > 0.69:
					shag = minf(0.46,0.22*q.x)
				elif shape == SKULL and (p.z < 2.87 or p.y > 4.13):
					shag = 0.31 + 0.21 * maxf(0.0,-n.y)
				elif shape == NOSE or tint.a < 0.9:
					uv = Vector2(p.x+0.77*p.z,t*0.43)
				row[i] = _count
				_vertex(p,n,dye,uv)
				if shag > 0.0 and j > 0 and j < rings:
					_lock(p,n,dye,shag,uv)
			if j > 0:
				for i in sides:
					var h := (i+1) % sides
					_triangle(prior[i],row[i],prior[h])
					_triangle(prior[h],row[i],row[h])
			var swap := prior
			prior = row
			row = swap

	func _leg(i: int) -> void:
		var at := hip(i)
		at.y = 0.0
		var bone := LEG + 3*i
		var fore := i < 2
		_loft([
			Vector4(4.02 if fore else 3.78,0,0.04,0.12),Vector4(3.43,0,0.49,0.73),
			Vector4(2.83,0.03,0.599,0.76),Vector4(2.24,0.01,0.54,0.64),
			Vector4(1.71,-0.08 if fore else 0.09,0.428,0.51),Vector4(1.22,0,0.372,0.394),
			Vector4(0.98,-0.02,0.371,0.41),Vector4(0.62,-0.065,0.32,0.345),
			Vector4(0.39,-0.02,0.342,0.366),Vector4(0.19,0.051,0.392,0.43),
			Vector4(0.047,0.043,0.396,0.446),Vector4(0,0.03,0.345,0.38),Vector4(-0.015,0,0,0)
		],bone,MANE,SHADE,22,2,SHANK,at)
		for j in 4:
			var angle := (j-1.5)*0.46
			var toe := at + Vector3(0.35*sin(angle),0,0.04+0.389*cos(angle))
			_loft([Vector4(0,0.24,-0.06,0.014),Vector4(0,0.15,0,0.092),Vector4(0,0.037,0.019,0.096),Vector4(0,0.023,0.016,0.01)],bone+2,HIDE,HORN,9,2,ROUND,toe)

	func _face(i: int) -> void:
		var s := float(i*2-1)
		_loft([Vector4(s*0.57,4.29,2.44,0.08),Vector4(s*0.936,4.04,2.32,0.477),Vector4(s*1.104,3.62,2.15,0.62),Vector4(s*1.185,3.12,2.09,0.474),Vector4(s*1.12,2.79,2.21,0.171),Vector4(s*1.079,2.746,2.213,0.003)],EAR+i,WOOL,FOLD_SKIN,22,3,ROUND,Vector3.ZERO,0.245)
		_loft([Vector4(s*0.77,4.17,2.56,0.099),Vector4(s*1.081,3.91,2.67,0.105),Vector4(s*1.211,3.48,2.61,0.071),Vector4(s*1.22,3.02,2.42,0.064),Vector4(s*1.1,2.76,2.2,0.01)],EAR+i,MANE,SHADE,12,3)
		_loft([Vector4(s*0.248,3.78,3.153,0.125),Vector4(s*0.493,3.875,3.202,0.179),Vector4(s*0.693,3.829,3.07,0.159),Vector4(s*0.862,3.59,2.78,0.086),Vector4(s*0.9,3.48,2.65,0.01)],HEAD,MANE,SHADE,16,3)
		var eye := Vector3(s*0.641,3.622,3.115)
		var outward := Vector3(s*0.76,0,0.65)
		_loft([Vector4(0,0.132,0,0.012),Vector4(0,0.02,0,0.134),Vector4(0,-0.083,0,0.099),Vector4(0,-0.125,0,0.001)],HEAD,FOLD_SKIN,HIDE,16,3,ROUND,eye)
		_loft([Vector4(0,0.056,0,0.001),Vector4(0,0.008,0,0.067),Vector4(0,-0.05,0,0.001)],HEAD,EYE,Color("60352200"),16,3,ROUND,eye+outward*0.094)
		_loft([Vector4(0,0.014,0,0.001),Vector4(0,0,0,0.013),Vector4(0,-0.014,0,0.001)],HEAD,IVORY,HORN,8,2,ROUND,eye+outward*0.157+Vector3.UP*0.019)
		_loft([Vector4(s*0.401,3.45,2.86,0.27),Vector4(s*0.53,3.12,3.07,0.364),Vector4(s*0.665,2.817,3.355,0.338),Vector4(s*0.742,2.627,3.563,0.273),Vector4(s*0.754,2.61,3.582,0.199)],HEAD,WOOL,HIDE,22,3)
		_loft([
			Vector4(s*0.655,2.847,3.31,0.246),Vector4(s*0.793,2.52,3.68,0.234),
			Vector4(s*1.077,2.115,4.231,0.207),Vector4(s*1.323,1.951,4.879,0.172),
			Vector4(s*1.32,2.036,5.51,0.146),Vector4(s*1.107,2.384,5.989,0.116),
			Vector4(s*0.783,2.933,6.148,0.07),Vector4(s*0.463,3.407+s*0.077,5.956,0.035),
			Vector4(s*0.314,3.628+s*0.114,5.697,0.002)
		],HEAD,Color("b8986d40"),IVORY,24,5)

	func sculpt() -> ArrayMesh:
		_rng.seed = 34973
		begin(Mesh.PRIMITIVE_TRIANGLES)
		_loft([
			Vector4(-2.836,2.91,0.001,0.001),Vector4(-2.666,2.91,0.71,0.72),
			Vector4(-2.21,2.935,1.112,1.08),Vector4(-1.54,2.991,1.253,1.264),
			Vector4(-0.74,3.042,1.352,1.389),Vector4(0.08,3.079,1.382,1.447),
			Vector4(0.761,3.177,1.306,1.555),Vector4(1.236,3.222,1.21,1.601),
			Vector4(1.79,3.231,1.075,1.381),Vector4(2.179,3.293,0.848,1.119),Vector4(2.525,3.382,0.27,0.68)
		],BODY,WOOL,MANE,48,5,BARREL)
		_loft([Vector4(0,3.43,-2.57,0.154),Vector4(0,3.07,-2.868,0.098),Vector4(0,2.39,-2.947,0.058),Vector4(0,1.91,-2.9,0.109),Vector4(0,1.54,-2.95,0.007)],TAIL,WOOL,SHADE,12,3)
		for i in 4:
			_leg(i)
		_loft([
			Vector4(4.912,2.35,0.001,0.001),Vector4(4.816,2.348,0.421,0.453),
			Vector4(4.552,2.353,0.737,0.789),Vector4(4.104,2.357,0.897,0.947),
			Vector4(3.72,2.372,0.93,0.993),Vector4(3.357,2.354,0.894,0.961),
			Vector4(3.024,2.366,0.76,0.892),Vector4(2.763,2.453,0.572,0.711),Vector4(2.706,2.501,0.03,0.127)
		],HEAD,MANE,SHADE,40,4,SKULL)
		_loft([Vector4(0,2.81,2.02,0.35),Vector4(0,2.63,2.53,0.44),Vector4(0,2.624,2.984,0.311),Vector4(0,2.759,3.226,0.013)],JAW,WOOL,FOLD_SKIN,20,3,ROUND,Vector3.ZERO,1.46)
		_loft([Vector4(0,2.74,2.57,0.23),Vector4(0,2.781,2.94,0.211),Vector4(0,2.78,3.25,0.02)],HEAD,Color("220f1080"),Color("471e1b80"),16,3,ROUND,Vector3.ZERO,1.77)
		for i in 2:
			_face(i)
		_loft(SNOUT,TRUNK,HIDE,FOLD_SKIN,24,15,NOSE)
		var end := TRUNK + SNOUT.size()-1
		_loft([Vector4(0,0.91,4.48,0.108),Vector4(0,0.976,4.452,0.114),Vector4(0,0.985,4.445,0.001)],end,HIDE,FOLD_SKIN,20,2)
		for side: int in [-1,1]:
			_loft([Vector4(side*0.047,0.953,4.455,0.036),Vector4(side*0.047,0.986,4.45,0.04),Vector4(side*0.047,0.993,4.448,0.001)],end,EYE,EYE,10,2)
		var noise := FastNoiseLite.new()
		noise.frequency = 0.123
		noise.fractal_octaves = 4
		var grain := noise.get_seamless_image(256,256)
		grain.generate_mipmaps()
		var material := ShaderMaterial.new()
		material.shader = preload("res://mammoth_coat.gdshader")
		material.set_shader_parameter("grain",ImageTexture.create_from_image(grain))
		set_material(material)
		return commit()
