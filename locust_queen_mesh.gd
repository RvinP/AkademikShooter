extends "res://worm_tissue.gd"

const PITCH := Color("100c11")
const SHELL := Color("29242c")
const EDGE := Color("66504a")
const BRASS := Color("8e4f19")
const GOLD := Color("ffce62")
const BLOOD := Color("630c0e")
const FIRE := Color("ff420f")
const ASH := Color("b49378")
const BONE := Color("ffedc5")
const SHADOW := Color("35171a")

func _init() -> void:
	super()
	var grain: Texture2D = material.get_shader_parameter("grain")
	material.shader = preload("res://locust_queen.gdshader")
	material.set_shader_parameter("grain",grain)

func _hill(x: float, y: float, width: float, height: float) -> float:
	return exp(-x*x/(width*width)-y*y/(height*height))

func _cheek(x: float, y: float, z: float) -> void:
	var u := absf(x)
	var eye := y-0.31-0.22*(u-0.47)
	var socket := _hill(u-0.47,eye,0.327,0.207)
	var brow := _hill(u-0.46,eye-0.213+1.1*(u-0.43)*(u-0.43),0.432,0.123)
	var malar := _hill(u-0.71,y+0.006-0.29*(u-0.68),0.316,0.182)
	var furrow := _hill(u-0.104+0.26*(0.47-y),y-0.55,0.031,0.194)
	var bridge := _hill(u,y-0.145,0.123,0.326)
	var alar := _hill(u-0.162,y+0.097,0.087,0.079)
	var nostril := _hill(u-0.132,y+0.138-0.26*(u-0.132),0.064,0.031)
	var sneer := _hill(u-0.297+0.82*(y+0.18),y+0.298,0.056,0.24)
	var jowl := _hill(u-0.76,y+0.47,0.17,0.34)
	var mouth := Vector2(x/0.53,(y+0.721+0.03*x)/0.447).length()
	var throat := 1.0-smoothstep(0.82,1.0,mouth)
	var lips := _hill(mouth-1.024,0,0.128,1.0)
	z += 0.194*brow-0.214*socket+0.185*malar-0.04*furrow-0.131*jowl
	z += 0.238*bridge+0.252*_hill(x,y+0.055,0.145,0.117)+0.139*alar-0.092*nostril
	z += 0.194*_hill(x,y+1.09,0.54,0.54)+0.117*lips-0.063*sneer-0.51*throat
	var shadow := clampf(1.46*socket+0.52*furrow+0.46*jowl+0.56*sneer+2.35*nostril,0.0,1.0)
	var tears := _hill(u-0.53+0.038*sin(13*x+y*6),y+0.04,0.032,0.32)
	var skin := ASH.lerp(BONE,0.36*malar+0.43*brow+0.28*bridge)
	skin = skin.lerp(SHADOW,shadow).lerp(BLOOD,0.68*tears)
	skin = skin.lerp(Color("6c2021"),1.0-smoothstep(1.04,1.32,mouth)).lerp(Color("0b0205"),throat)
	skin.a = 0.0
	_surface.set_color(skin)
	_surface.add_vertex(Vector3(x,y,z))

func _visage() -> void:
	const SIDES := 152
	const ROWS := 96
	for j in ROWS+1:
		var latitude := 3.136*(float(j)/ROWS-0.5)
		var y := sin(latitude)*1.49
		var width := 1.21*cos(latitude)*(1.0-0.14*smoothstep(0.26,1.38,-y))
		for i in SIDES:
			var angle := TAU*i/SIDES
			var x := width*sin(angle)
			var z := 1.11*cos(latitude)*cos(angle)
			if z > 0:
				_cheek(x,y,z)
			else:
				_surface.set_color(Color(0.29,0.19,0.15,0))
				_surface.add_vertex(Vector3(x,y,z))
			if j > 0:
				var p := _index+i
				var q := _index+(i+1)%SIDES
				_surface.add_index(p-SIDES)
				_surface.add_index(p)
				_surface.add_index(q-SIDES)
				_surface.add_index(q-SIDES)
				_surface.add_index(p)
				_surface.add_index(q)
		_index += SIDES

func _snarl(s: int) -> void:
	grow([Vector4(s*0.47,0.31,0.72,0.18),Vector4(s*0.47,0.31,0.894,0.247),Vector4(s*0.46,0.312,0.984,0.202),Vector4(s*0.45,0.307,1.039,0.105),Vector4(s*0.45,0.302,1.053,0.005)],FIRE,Color("ffffcc"),0.49,18,1.0)
	grow([Vector4(s*0.183,0.247,1.037,0.012),Vector4(s*0.343,0.385,1.014,0.044),Vector4(s*0.572,0.45,0.916,0.054),Vector4(s*0.848,0.394,0.779,0.012)],SHADOW,PITCH,0.83,9)
	grow([Vector4(s*0.287,0.171,1.016,0.019),Vector4(s*0.513,0.14,0.999,0.049),Vector4(s*0.711,0.208,0.899,0.036),Vector4(s*0.938,0.3,0.692,0.002)],SHADOW,ASH,0.69,9)
	for i in 5:
		var x := (i+0.5)*0.109*s
		var arch := sqrt(1.0-x*x/0.29)
		for row: int in [-1,1]:
			var y := -0.721+0.455*arch*row-0.03*x
			var z := 1.125-0.49*x*x if row > 0 else 0.837+0.36*x*x
			var fang := i == 3
			var length := (0.25 if fang else 0.143+0.035*cos(i*3.09+s))*row
			grow([Vector4(x,y+0.051*row,z-0.055,0.054),Vector4(x,y,z,0.066),Vector4(x*1.013,y-length*0.56,z+0.025,0.054),Vector4(x*0.975,y-length,z+0.016,0.01 if fang else 0.041),Vector4(x*0.97,y-length*1.04,z+0.005,0.004)],Color("905039"),BONE,0.81,8)
	var saliva := s*0.369
	grow([Vector4(saliva,-0.437,1.062,0.029),Vector4(saliva*1.05,-0.62,1.01,0.009),Vector4(saliva*1.047,-0.81,0.978,0.006),Vector4(saliva,-1.053,0.913,0.024)],Color("b67854"),Color("ebaf7c"),1.0,6)

func _crown() -> void:
	for j in 3:
		var band: Array[Vector4] = []
		for i in 49:
			var a := TAU*i/48.0
			var radius := 1.13+0.036*j
			var y := 0.918+0.139*j-0.204*pow(maxf(cos(a),0),8.0)
			band.append(Vector4(sin(a)*radius,y,cos(a)*radius,0.144 if j == 1 else 0.068))
		grow(band,BRASS if j == 1 else GOLD,BRASS if j == 1 else GOLD,1.0,10)
	for i in 12:
		var turn := Basis(Vector3.UP,TAU*i/12.0)
		var h := 3.04 if i == 0 else 2.67-0.61*(i%2)
		var foot := 0.69 if i == 0 else 0.881
		grow([Vector4(0,foot,1.1,0.17),Vector4(0,1.148,1.218,0.292),Vector4(0,1.46,1.335,0.196),Vector4(0,h-0.49,1.57,0.137),Vector4(0,h-0.224,1.719,0.069),Vector4(0,h,1.761,0.003)],BRASS,GOLD,0.65,7,0,turn)
		for s: int in [-1,1]:
			grow([Vector4(s*0.021,foot,1.238,0.041),Vector4(s*0.237,1.113,1.338,0.068),Vector4(s*0.298,1.45,1.418,0.043),Vector4(s*0.161,h-0.53,1.552,0.054),Vector4(0,h-0.216,1.725,0.008)],GOLD,GOLD,0.81,7,0,turn)
		grow([Vector4(0,foot-0.17,1.212,0.002),Vector4(0,foot+0.178,1.375,0.162),Vector4(0,1.423,1.458,0.091),Vector4(0,h-0.346,1.697,0.005)],BRASS,GOLD,0.68,6,0,turn)
		grow([Vector4(0,foot-0.084,1.363,0.004),Vector4(0,foot+0.158,1.473,0.115),Vector4(0,foot+0.409,1.485,0.003)],BLOOD,FIRE,0.9,6,0.63,turn)

func _locks(s: int, rng: RandomNumberGenerator) -> void:
	for i in 47:
		var a := rng.randf_range(0.816,2.88)
		var reach := rng.randf_range(2.42,4.27)
		var thickness := rng.randf_range(0.042,0.174)
		var drift := rng.randf_range(0.21,1.24)
		var phase := rng.randf_range(0,TAU)
		var strand: Array[Vector4] = []
		for j in 12:
			var t := j/11.0
			var radius := 1.046+0.259*sin(PI*t)+drift*t+0.103*sin(t*9.0+phase)
			var x := s*(radius*sin(a)+0.116*sin(t*13.0+phase)*t)
			var z := radius*cos(a)+0.14*cos(t*8.6+phase)*t
			strand.append(Vector4(x,1.138-reach*t,z,thickness*(1.015-t*t)))
		grow(strand,PITCH,EDGE if i%7 == 0 else Color("39211c"),0.61,6)

func portrait() -> ArrayMesh:
	_visage()
	var rng := RandomNumberGenerator.new()
	rng.seed = 6771
	for s: int in [-1,1]:
		_snarl(s)
		_locks(s,rng)
	_crown()
	return finish()

func thorax() -> ArrayMesh:
	grow([Vector4(0,0.22,-3.39,0.04),Vector4(0,0.19,-2.83,1.2),Vector4(0,-0.01,-1.69,1.93),Vector4(0,0,-0.52,2.38),Vector4(0,0.01,0.74,2.28),Vector4(0,0.26,1.52,1.74),Vector4(0,0.43,2.11,1.23),Vector4(0,0.57,2.35,0.05)],SHELL,PITCH,0.82,32)
	for i in 5:
		var z := 0.81-0.754*i
		var r := 2.441-0.077*i*i
		grow([Vector4(0,0.22,z-0.76,r*0.67),Vector4(0,0.09,z-0.48,r*0.98),Vector4(0,0.03,z-0.37,r*1.022),Vector4(0,0.01,z-0.13,r),Vector4(0,0,z+0.27,r*0.9)],EDGE,PITCH,0.79,28)
	for s: int in [-1,1]:
		for i in 5:
			var u := i/4.0
			var x := s*(1.84-0.39*u)
			var y := 0.15-1.33*u
			var z := 1.53-0.81*u
			grow([Vector4(x*1.24,y+0.43,z-1.1,0.16),Vector4(x*1.07,y+0.22,z,0.28),Vector4(x*0.75,y-0.26,z+0.44,0.161),Vector4(0,y-0.61,z+0.61,0.053)],BLOOD,FIRE,0.67,9,0.83)
			grow([Vector4(x*1.26,y+0.49,z-1.26,0.35),Vector4(x*1.11,y+0.13,z,0.296),Vector4(x*0.832,y-0.34,z+0.53,0.252),Vector4(x*0.46,y-0.51,z+0.709,0.174),Vector4(0,y-0.71,z+0.77,0.031)],PITCH,EDGE,0.73,12)
		for i in 4:
			var x := s*(1.52+0.208*i)
			var y := 0.68-0.17*i
			var z := 1.5-0.58*i
			grow([Vector4(x*0.59,y-0.78,z+0.42,0.28),Vector4(x,y,z,0.734),Vector4(x*1.181,y+0.53,z-0.52,0.671),Vector4(x*1.32,y+0.92,z-1.14,0.44),Vector4(x*1.41,y+1.48,z-1.73,0.002)],SHELL,EDGE,0.83,16)
			grow([Vector4(x*0.718,y-0.639,z+0.68,0.204),Vector4(x*1.08,y,z+0.54,0.316),Vector4(x*1.317,y+0.51,z-0.01,0.218),Vector4(x*1.461,y+1.1,z-1.05,0.004)],BRASS,GOLD,0.53,9)
			grow([Vector4(x*1.08,y-0.1,z+0.689,0.107),Vector4(x*1.286,y+0.429,z+0.23,0.067),Vector4(x*1.482,y+0.973,z-0.794,0.012)],BRASS,GOLD,0.83,8)
		grow([Vector4(s*1.52,0.23,1.37,0.32),Vector4(s*2.18,-0.48,1.91,0.464),Vector4(s*2.2,-0.84,2.84,0.392),Vector4(s*1.87,-0.78,3.546,0.352),Vector4(s*1.36,-0.51,3.974,0.203),Vector4(s*0.906,0.14,4.047,0.01)],PITCH,EDGE,0.85,15)
		grow([Vector4(s*2.175,-0.982,2.142,0.12),Vector4(s*2.218,-1.133,2.901,0.128),Vector4(s*1.851,-1.04,3.738,0.141),Vector4(s*1.398,-0.583,4.112,0.068),Vector4(s*0.92,0.109,4.074,0.004)],BRASS,GOLD,0.61,8)
		for i in 5:
			var x := s*(1.284+0.173*i)
			var y := -0.462-0.093*i
			var z := 3.921-0.139*i
			grow([Vector4(x,y-0.11,z,0.128),Vector4(x*0.955,y+0.211,z,0.091),Vector4(x*0.858,y+0.503,z-0.142,0.002)],BLOOD,BONE,0.79,7)
	grow([Vector4(0,-0.068,1.924,0.17),Vector4(0,-0.81,2.257,0.368),Vector4(0,-1.38,1.803,0.173),Vector4(0,-2.078,1.84,0.003)],BRASS,GOLD,0.69,8)
	grow([Vector4(0,-0.52,2.394,0.012),Vector4(0,-0.825,2.504,0.193),Vector4(0,-1.36,2.007,0.002)],BLOOD,FIRE,0.91,7,0.74)
	return finish()

func femur() -> ArrayMesh:
	grow([Vector4(0,0,-0.141,0.04),Vector4(0,0,0,0.43),Vector4(0,-0.066,0.24,0.512),Vector4(0,-0.028,0.53,0.31),Vector4(0,0,0.81,0.286),Vector4(0,0,1.064,0.22)],PITCH,BLOOD,1.0,12)
	grow([Vector4(0,0,0.11,0.34),Vector4(0,0.047,0.306,0.543),Vector4(0,0.059,0.61,0.415),Vector4(0,0.092,0.821,0.261),Vector4(0,0.348,1.06,0.004)],SHELL,EDGE,1.0,13)
	for s: int in [-1,1]:
		grow([Vector4(s*0.289,0.21,0.132,0.076),Vector4(s*0.396,0.387,0.33,0.113),Vector4(s*0.298,0.331,0.602,0.078),Vector4(s*0.121,0.225,0.902,0.01)],BRASS,GOLD,0.78,7)
		for i in 4:
			var z := 0.23+0.134*i
			grow([Vector4(s*0.172,-0.212,z,0.156),Vector4(s*0.249,-0.425,z-0.036,0.109),Vector4(s*0.301,-0.648,z-0.139,0.004)],SHELL,EDGE,0.77,7)
	return finish()

func tibia() -> ArrayMesh:
	grow([Vector4(0,0.079,-0.123,0.028),Vector4(0,0.033,-0.072,0.354),Vector4(0,0,0,0.449),Vector4(0,0.194,0.184,0.329),Vector4(0,0.294,0.472,0.201),Vector4(0,0.246,0.648,0.173),Vector4(0,0.205,0.727,0.227),Vector4(0,0.131,0.826,0.152),Vector4(0,0,1,0.003)],SHELL,PITCH,1.08,15)
	grow([Vector4(0,0.315,-0.213,0.004),Vector4(0,0.421,-0.081,0.138),Vector4(0,0.326,0.001,0.376),Vector4(0,0.384,0.11,0.26),Vector4(0,0.493,0.347,0.141),Vector4(0,0.46,0.573,0.003)],BRASS,SHELL,0.79,12)
	grow([Vector4(0,0.367,-0.182,0.002),Vector4(0,0.498,-0.023,0.137),Vector4(0,0.646,0.071,0.114),Vector4(0,0.581,0.31,0.008)],GOLD,BRASS,0.73,8)
	for s: int in [-1,1]:
		grow([Vector4(s*0.28,0.055,-0.044,0.071),Vector4(s*0.391,0.18,0.054,0.13),Vector4(s*0.269,0.206,0.234,0.078),Vector4(s*0.166,0.273,0.55,0.006)],BLOOD,FIRE,0.84,8,0.74)
		grow([Vector4(s*0.097,0.251,0.672,0.091),Vector4(s*0.22,0.28,0.757,0.097),Vector4(s*0.308,0.219,0.812,0.051),Vector4(s*0.354,0.097,0.913,0.003)],SHELL,EDGE,0.83,7)
		for j in 5:
			var z := 0.18+0.104*j
			grow([Vector4(s*0.17,0.271,z,0.095),Vector4(s*0.26,0.384,z-0.018,0.072),Vector4(s*0.39,0.5,z-0.098,0.004)],SHELL,EDGE,0.83,7)
	return finish()

func link() -> ArrayMesh:
	grow([Vector4(0,0,-0.25,0.117),Vector4(0,0,-0.03,0.54),Vector4(0,0,0.58,0.49),Vector4(0,0,0.913,0.456),Vector4(0,0,1.16,0.259)],BLOOD,FIRE,1.0,14,0.83)
	grow([Vector4(0,0,-0.119,0.456),Vector4(0,0,0.086,0.698),Vector4(0,0.051,0.431,0.735),Vector4(0,0.026,0.689,0.666),Vector4(0,0,0.819,0.486)],SHELL,PITCH,1.03,16)
	grow([Vector4(0,0.44,0.616,0.194),Vector4(0,0.689,0.391,0.251),Vector4(0,0.894,0.111,0.15),Vector4(0,1.081,-0.281,0.004)],BRASS,GOLD,0.61,9)
	for s: int in [-1,1]:
		grow([Vector4(s*0.404,-0.236,-0.083,0.128),Vector4(s*0.705,-0.143,0.239,0.193),Vector4(s*0.689,-0.071,0.586,0.13),Vector4(s*0.466,-0.202,0.96,0.003)],EDGE,BRASS,0.78,9)
		grow([Vector4(s*0.52,0.303,0.091,0.08),Vector4(s*0.682,0.206,0.405,0.053),Vector4(s*0.631,0.059,0.701,0.008)],BRASS,GOLD,0.71,7)
	return finish()

func stinger() -> ArrayMesh:
	grow([Vector4(0,0,-0.21,0.068),Vector4(0,0,-0.067,0.434),Vector4(0,0.057,0.067,0.546),Vector4(0,0.132,0.26,0.459),Vector4(0,0.182,0.454,0.261),Vector4(0,0.148,0.704,0.153),Vector4(0,0,1,0.003)],BLOOD,FIRE,0.89,16,1.0)
	for i in 6:
		var turn := Basis(Vector3.BACK,i*TAU/6.0)
		grow([Vector4(0,0.161,-0.209,0.121),Vector4(0,0.406,-0.026,0.24),Vector4(0,0.53,0.144,0.164),Vector4(0,0.531,0.346,0.077),Vector4(0,0.434,0.55,0.004)],SHELL,BRASS,0.9,9,0,turn)
	grow([Vector4(0,0.42,0.17,0.154),Vector4(0,0.351,0.416,0.174),Vector4(0,0.232,0.701,0.124),Vector4(0,0,1,0.002)],BRASS,GOLD,0.69,10)
	return finish()

func wing(s: int) -> ArrayMesh:
	const ROW := 26
	const RIBS := 8
	var film := SurfaceTool.new()
	film.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1817+s
	var previous := PackedVector3Array()
	previous.resize(ROW)
	for j in RIBS:
		var v := j/float(RIBS-1)
		var rib: Array[Vector4] = []
		for i in ROW:
			var t := i/float(ROW-1)
			var spread := pow(sin(PI*t),0.73)
			var tear := rng.randf_range(0.0,0.85) if j == RIBS-1 else 0.0
			var u := t + spread*rng.randf_range(-0.013,0.013)
			var x := 6.96*u+spread*(0.62*v-0.18*tear)
			var y := 4.65*u+spread*(1.042-2.67*v+tear+0.12*sin(9.0*t+v))
			var z := -1.84*u+spread*(0.37*sin(PI*v)+0.07*cos(PI*j))
			var p := Vector3(s*x,y,z)
			var width := (0.106 if j == 0 else 0.048)*(1.0-0.74*t)
			rib.append(Vector4(p.x,p.y,p.z,width))
			var amber := Color("a04727").lerp(Color("f3d9a1"),rng.randf_range(0.18,1.0))
			amber.a = 0.21+0.31*(1.0-t)+0.114*cos(PI*j)
			film.set_color(amber)
			film.add_vertex(p)
			if j > 0 and i > 0:
				var k := j*ROW+i
				if rng.randf() > v*v*t*0.41:
					film.add_index(k-ROW-1)
					film.add_index(k-ROW)
					film.add_index(k)
					film.add_index(k)
					film.add_index(k-1)
					film.add_index(k-ROW-1)
				if i < ROW-1 and rng.randf() > 0.51:
					var root := previous[i]
					var mid := p.lerp(root,0.53)+Vector3(s*0.041,0.034,0.052)
					grow([Vector4(root.x,root.y,root.z,0.021),Vector4(mid.x,mid.y,mid.z,0.011),Vector4(p.x,p.y,p.z,0.015)],EDGE,BRASS,0.74,5)
			previous[i] = p
		grow(rib,SHELL,GOLD if j == 0 else BRASS,0.78,7)
	var mesh := finish()
	var amber_glass := StandardMaterial3D.new()
	amber_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amber_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	amber_glass.vertex_color_use_as_albedo = true
	amber_glass.roughness = 0.29
	amber_glass.emission_enabled = true
	amber_glass.emission = Color("65351a")
	film.generate_normals()
	film.set_material(amber_glass)
	film.commit(mesh)
	return mesh
