extends RefCounted

const Tissue = preload("res://worm_tissue.gd")
const Flint = preload("res://clan_flint.gd")
enum { SPEAR, HOUND, AXE, SHAMAN }
const FUR := Color("35241d")
const SINEW := Color("85553a")
const PITCH := Color("180f12")
const CHALK := Color("ebcd95")
const OCHRE := Color("bc3821")
const STONE := Color("736960")
const SIDES := [-1.0,1.0]
static var _cache := {}
static var mottling: ImageTexture
var material := ShaderMaterial.new()
var close: Array[Mesh] = []
var distant: Array[Mesh] = []
var _hide := Tissue.new()
var _sides: int
var _hound: bool
var _kind: int

static func get_hide(kind: int):
	if not _cache.has(kind):
		_cache[kind] = new(kind)
	return _cache[kind]

func _init(kind: int) -> void:
	_kind = kind
	_hound = kind == HOUND
	if not mottling:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.067
		noise.fractal_octaves = 3
		var image := noise.get_seamless_image(256,256)
		image.generate_mipmaps()
		mottling = ImageTexture.create_from_image(image)
	material.shader = preload("res://revenant_skin.gdshader")
	material.set_shader_parameter("mottling",mottling)
	for detail: int in [10,5]:
		_sides = detail
		var parts := close if detail == 10 else distant
		_face()
		parts.append(_hide.finish())
		for side: float in [1.0,-1.0]:
			_arm(side)
			var limb := _hide.finish()
			if kind == AXE and side < 0:
				var arrays := Flint.new().build().surface_get_arrays(0)
				var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				for j in points.size():
					points[j] += Vector3(-0.317,0.857,0)
				arrays[Mesh.ARRAY_VERTEX] = points
				limb.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			parts.append(limb)
		_chest()
		parts.append(_hide.finish())
		for side: float in [1.0,-1.0]:
			_leg(side)
			parts.append(_hide.finish())

func _face() -> void:
	var muzzle := 0.30 if _hound else 0.16
	var mask := CHALK if _kind != SPEAR else OCHRE
	_hide.grow([Vector4(0,1.43,0,0.076),Vector4(0,1.52,0.05,0.092),Vector4(0,1.66,0.03,0.146),Vector4(0,1.78,-0.01,0.106),Vector4(0,1.83,-0.03,0.015)],SINEW,PITCH,1.1,_sides)
	_hide.grow([Vector4(0,1.68,0.04,0.11),Vector4(0,1.65,muzzle,0.073),Vector4(0,1.625,muzzle+0.058,0.008)],mask,FUR,0.62,_sides)
	_hide.grow([Vector4(0,1.57,0.02,0.09),Vector4(0,1.52,muzzle,0.054),Vector4(0,1.52,muzzle+0.025,0.007)],PITCH,OCHRE,0.57,_sides)
	for s: float in SIDES:
		_hide.grow([Vector4(s*0.016,1.688,0.18,0.035),Vector4(s*0.088,1.712,0.126,0.046),Vector4(s*0.154,1.728,0.021,0.012)],mask,STONE,0.67,6)
		_hide.grow([Vector4(s*0.078,1.659,0.122,0.024),Vector4(s*0.071,1.666,0.171,0.021),Vector4(s*0.072,1.668,0.18,0.007)],OCHRE,Color("ffbb72"),0.72,6,2.4)
		if _kind != SPEAR:
			var crown := 1.94 if _kind == SHAMAN else 1.83
			_hide.grow([Vector4(s*0.09,1.68,0,0.059),Vector4(s*0.176,1.774,-0.03,0.045),Vector4(s*0.211,crown,-0.142,0.002)],FUR,CHALK,0.66,6)
		for j in (4 if _sides > 5 else 1):
			var z := muzzle-j*0.026
			_hide.grow([Vector4(s*0.05,1.624,z,0.014),Vector4(s*0.05,1.55+0.017*j,z+0.01,0.001)],STONE,CHALK,1,4)
		if _sides > 5:
			for j in 10:
				var x := s*(0.012+0.013*j)
				_hide.grow([Vector4(x*0.64,1.785,0.032,0.042),Vector4(x,1.78-0.007*j,-0.112,0.047),Vector4(x*1.14,1.48+0.065*sin(j*4.1),-0.18,0.002)],FUR,PITCH,1.1,4)

func _chest() -> void:
	var skin := FUR if _hound else SINEW
	_hide.grow([Vector4(0,0.76,0,0.156),Vector4(0,0.9,-0.028,0.205),Vector4(0,1.079,0,0.164),Vector4(0,1.31,0,0.252),Vector4(0,1.424,-0.046,0.274),Vector4(0,1.56,-0.026,0.115)],PITCH,skin,0.72,_sides+2)
	_hide.grow([Vector4(0,0.945,0,0.21),Vector4(0,0.92,0,0.23),Vector4(0,0.83,0,0.216)],OCHRE,FUR,0.72,_sides)
	for s: float in SIDES:
		_hide.grow([Vector4(s*0.267,1.33,-0.02,0.107),Vector4(s*0.177,1.45,-0.043,0.167),Vector4(s*0.069,1.545,-0.056,0.094)],PITCH,FUR,1.18,_sides)
		for j in (6 if _sides > 5 else 3):
			var x := s*(0.032+j*0.036)
			_hide.grow([Vector4(x,1.43-absf(x)*0.43,0.161,0.017),Vector4(x*0.65,1.23+absf(x)*0.31,0.187,0.003)],STONE,CHALK,0.7,4)
			_hide.grow([Vector4(x,0.91,0.121,0.046),Vector4(x*1.19,0.64+0.075*cos(j*2.7),0.154,0.002)],FUR,PITCH,0.56,4)
			_hide.grow([Vector4(x,1.42,-0.123,0.088),Vector4(x*1.24,1.43+0.18*sin(j*1.32),-0.32,0.006)],FUR,PITCH,0.73,5)

func _arm(s: float) -> void:
	var x := 0.316*s
	var skin := FUR if _hound else SINEW
	_hide.grow([Vector4(0.209*s,1.44,0,0.075),Vector4(x,1.365,0,0.127),Vector4(x*1.06,1.22,-0.031,0.084),Vector4(x*1.09,1.117,-0.049,0.069),Vector4(x*1.14,1.039,0.012,0.088),Vector4(x*1.11,0.893,0.085,0.05),Vector4(x*1.08,0.849,0.113,0.075),Vector4(x,0.783,0.151,0.035)],skin,FUR,1.07,_sides)
	_hide.grow([Vector4(x*1.10,1.143,-0.033,0.081),Vector4(x*1.14,1.035,0.01,0.096),Vector4(x*1.11,0.934,0.071,0.073)],PITCH,OCHRE,1,_sides)
	if _hound or s > 0:
		for j in (4 if _sides > 5 else 2):
			var z := 0.063+j*0.036
			_hide.grow([Vector4(x*1.08,0.86,z,0.025),Vector4(x*1.12,0.765,z+0.036,0.019),Vector4(x*0.94,0.65 if _hound else 0.757,z+0.069,0.002)],FUR,CHALK,1.0,4)
		return
	if _kind == AXE:
		_hide.grow([Vector4(-0.37,0.87,-0.17,0.01),Vector4(-0.34,0.84,0.11,0.033),Vector4(-0.31,0.86,0.59,0.023)],FUR,SINEW,1.0,6)
	else:
		_hide.grow([Vector4(-0.43,0.77,-0.61,0.008),Vector4(-0.343,0.85,0.112,0.024),Vector4(-0.25,1.04,1.18,0.022)],FUR,SINEW,1,6)
		_hide.grow([Vector4(-0.25,1.039,1.14,0.016),Vector4(-0.24,1.06,1.219,0.074),Vector4(-0.212,1.111,1.454,0.001)],STONE,CHALK,0.4,6)

func _leg(s: float) -> void:
	var x := s*0.117
	_hide.grow([Vector4(x,0.918,0,0.084),Vector4(x,0.722,0,0.118),Vector4(x,0.449,0.056,0.077),Vector4(x,0.334,-0.015,0.091),Vector4(x,0.11,-0.033,0.048),Vector4(x,0.032,-0.047,0.052)],SINEW,FUR,1.07,_sides)
	_hide.grow([Vector4(x,0.351,0,0.096),Vector4(x,0.152,-0.032,0.069),Vector4(x,0.082,-0.03,0.079)],FUR,PITCH,1.06,_sides)
	_hide.grow([Vector4(x,0.067,-0.085,0.04),Vector4(x,0.063,0.008,0.084),Vector4(x,0.041,0.18,0.041)],FUR,PITCH,0.74,_sides)
