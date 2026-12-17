extends SurfaceTool

const FLESH := Color(0.14, 0.095, 0.086, 0.0)
const HIDE := Color(0.092, 0.079, 0.074, 0.0)
const RUFF := Color(0.132, 0.126, 0.117, 0.5)
const MATTED := Color(0.074, 0.069, 0.068, 0.5)
const GUM := Color(0.12, 0.027, 0.023, 0.0)
const HORN := Color(0.38, 0.313, 0.217, 0.0)

var _rig: Skeleton3D
var _index := 0

func build(rig: Skeleton3D) -> ArrayMesh:
	_rig = rig
	begin(Mesh.PRIMITIVE_TRIANGLES)
	_grow("Hips", [Vector4(0,-0.16,0,0.04), Vector4(0,-0.06,0,0.205), Vector4(0,0.07,-0.025,0.19), Vector4(0,0.19,0,0.12)], MATTED, 0.79)
	_grow("Spine", [Vector4(0,-0.11,0,0.12), Vector4(0,0.08,-0.01,0.157), Vector4(0,0.26,0,0.23), Vector4(0,0.41,-0.041,0.31), Vector4(0,0.53,-0.036,0.254), Vector4(0,0.62,0.045,0.12), Vector4(0,0.64,0.1,0.02)], RUFF, 0.85, 14)
	_grow("Head", [Vector4(0,0.1,-0.19,0.02), Vector4(0,0.116,-0.067,0.152), Vector4(0,0.11,0.058,0.139), Vector4(0,0.084,0.159,0.083), Vector4(0,0.061,0.276,0.064), Vector4(0,0.072,0.318,0.046), Vector4(0,0.063,0.334,0.002)], HIDE, 0.89, 14)
	_grow("Head", [Vector4(0,0.038,0.065,0.081), Vector4(0,0.008,0.166,0.076), Vector4(0,0,0.28,0.055), Vector4(0,0.007,0.312,0.002)], GUM, 0.46)
	_grow("Jaw", [Vector4(0,-0.011,-0.058,0.069), Vector4(0,-0.048,0.067,0.096), Vector4(0,-0.072,0.16,0.065), Vector4(0,-0.057,0.235,0.044), Vector4(0,-0.051,0.246,0.001)], FLESH, 0.53)
	for s in [-1.0, 1.0]:
		var side := "R" if s < 0 else "L"
		_skull(side, s)
		_limbs(side, s)
		_hackles(s)
	generate_normals()
	return commit()

func _skull(side: String, s: float) -> void:
	_grow("Eye" + side, [Vector4(0,0,-0.027,0.01), Vector4(0,0,0,0.039), Vector4(0,0,0.023,0.028), Vector4(0,0,0.032,0.001)], Color.WHITE, 0.63)
	_grow("Head", [Vector4(s*0.02,0.137,0.157,0.016), Vector4(s*0.088,0.164,0.112,0.045), Vector4(s*0.156,0.183,0.012,0.009)], MATTED)
	_grow("Head", [Vector4(s*0.081,0.159,-0.024,0.06), Vector4(s*0.128,0.234,-0.071,0.048), Vector4(s*0.173,0.313,-0.176,0.001)], HIDE, 0.45, 7)
	_grow("Head", [Vector4(s*0.08,0.09,0.126,0.043), Vector4(s*0.114,0.054,0.053,0.063), Vector4(s*0.172,-0.06,-0.086,0.001)], RUFF)
	for tooth in 4:
		var z := 0.262 - tooth * 0.029
		var x := s * (0.051 + tooth * 0.006)
		var tip := -0.058 if tooth == 0 else -0.021
		_grow("Head", [Vector4(x,0.035,z,0.014), Vector4(x,0.003,z,0.009), Vector4(x,tip,z-0.013,0.001)], HORN, 1.0, 5)

func _limbs(side: String, s: float) -> void:
	_grow("Thigh" + side, [Vector4(0,0.11,0,0.042), Vector4(0,0,0,0.115), Vector4(0,-0.15,0.019,0.121), Vector4(0,-0.32,0.009,0.082), Vector4(0,-0.43,0,0.068), Vector4(0,-0.487,0,0.003)], HIDE, 1.18)
	_grow("Knee" + side, [Vector4(0,0.055,0,0.016), Vector4(0,0,0,0.068), Vector4(0,-0.104,-0.025,0.079), Vector4(0,-0.32,-0.028,0.036), Vector4(0,-0.434,0,0.045), Vector4(0,-0.469,0,0.002)], FLESH, 1.22)
	_grow("Foot" + side, [Vector4(0,0.019,-0.051,0.003), Vector4(0,0,-0.006,0.05), Vector4(0,-0.078,0.075,0.055), Vector4(0,-0.099,0.13,0.073), Vector4(0,-0.115,0.209,0.006)], HIDE, 0.54)
	_grow("Arm" + side, [Vector4(0,0.139,0,0.004), Vector4(0,0.023,0,0.145), Vector4(0,-0.12,-0.01,0.119), Vector4(0,-0.269,0.024,0.087), Vector4(0,-0.398,0,0.069), Vector4(0,-0.451,0,0.007)], MATTED)
	_grow("Elbow" + side, [Vector4(0,0.071,-0.029,0.008), Vector4(0,-0.008,0,0.07), Vector4(0,-0.136,0.002,0.093), Vector4(0,-0.322,0.013,0.06), Vector4(0,-0.48,0,0.049), Vector4(0,-0.51,0,0.007)], FLESH, 1.13)
	_grow("Hand" + side, [Vector4(0,0.038,0,0.02), Vector4(0,-0.013,0,0.047), Vector4(0,-0.091,0.011,0.059), Vector4(0,-0.144,0.018,0.008)], HIDE, 1.35)
	for finger in 4:
		var z := (finger - 1.5) * 0.039
		var y := -0.247 + absf(z) * 0.94
		_grow("Hand" + side, [Vector4(0,-0.078,z+0.009,0.023), Vector4(s*0.019,y+0.076,z*1.35,0.018), Vector4(0,y+0.028,z*1.47,0.012), Vector4(-s*0.037,y,z*1.51,0.001)], FLESH, 1.0, 6)
		_grow("Foot" + side, [Vector4(z,-0.092,0.121,0.023), Vector4(z,-0.106,0.191,0.021), Vector4(z,-0.135,0.252-absf(z),0.001)], HORN, 0.85, 5)

func _hackles(s: float) -> void:
	for i in 12:
		var t := i / 11.0
		var x := s * (0.055 + 0.227 * t)
		var y := 0.472 + 0.066 * sin(i * 2.4 + s)
		var z := -0.46 + 0.27 * t * t + 0.045 * cos(i * 4.1)
		_grow("Spine", [Vector4(x,0.43,-0.075,0.072), Vector4(x*1.12,y,-0.192,0.062), Vector4(x*1.47,y-0.172,z,0.001)], RUFF if i % 3 else MATTED, 0.81, 6)
	for i in 6:
		var t := i / 5.0
		var y := 0.24 + 0.255 * t
		var x := s * (0.134 + 0.162 * t)
		_grow("Spine", [Vector4(x,y,0,0.09), Vector4(x*1.1,y-0.068,-0.102,0.073), Vector4(x*1.29,y-0.22,-0.24+0.08*sin(i*2.7),0.001)], MATTED, 0.87, 6)

func _grow(joint: String, path: Array[Vector4], dye: Color, squash := 1.0, sides := 10) -> void:
	var bone := _rig.find_bone(joint)
	var origin := _rig.get_bone_global_rest(bone).origin
	set_bones(PackedInt32Array([bone, 0, 0, 0]))
	set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
	set_color(dye)
	var right := Vector3.RIGHT
	for ring in path.size():
		var knot := path[ring]
		var center := origin + Vector3(knot.x, knot.y, knot.z)
		var axis := path[mini(ring + 1, path.size() - 1)] - path[maxi(ring - 1, 0)]
		var tangent := Vector3(axis.x, axis.y, axis.z).normalized()
		var up := tangent.cross(right).normalized()
		right = up.cross(tangent)
		for i in sides:
			var a := TAU * i / sides
			var spoke := right * cos(a) + up * (sin(a) * squash)
			var point := center + spoke * knot.w
			set_uv(Vector2(point.x + 0.53 * point.z, point.y - 0.39 * point.z))
			add_vertex(point)
			if ring > 0:
				var p := _index + i
				var q := _index + (i + 1) % sides
				add_index(p - sides)
				add_index(p)
				add_index(q - sides)
				add_index(q - sides)
				add_index(p)
				add_index(q)
		_index += sides
