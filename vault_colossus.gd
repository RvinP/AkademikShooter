extends "res://sunken_vault.gd"

const BASALT := Color("14232b")
const PLATE := Color("476467")
const RIM := Color("93a397")
const BONE := Color("c4b397")
const GILL := Color("36a699")
const MUSCLE := Color("683b34")

var _globe: MeshInstance3D
var _shell := Tissue.new()
var _claws: Array[MeshInstance3D] = []
var _sway := 0.0

func _ready() -> void:
	super()
	for child in get_children():
		if child is MeshInstance3D and child.material_override == _iris:
			_globe = child
			break
	unseal(7.6)
	_shell.material.shader = preload("res://vault_chitin.gdshader")
	_shell.material.set_shader_parameter("patina", preload("res://siege_patina.png"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6347
	for s: int in [-1, 1]:
		_carapace(s, rng)
		_gills(s, rng)
	_shell.attach(self)
	_chela()
	var claw := _shell.finish()
	for i in 2:
		var hand := MeshInstance3D.new()
		hand.mesh = claw
		hand.extra_cull_margin = 6.0
		add_child(hand)
		_claws.append(hand)

func pose(t: float, aperture: float, recoil: float, alarm: float, sink: float) -> void:
	_sway = 4.0 * sin(1.7 * t) + 32.0 * sink
	var gap := 12.8 * aperture
	_upper.position.y = gap + 1.0
	_lower.position.y = -_upper.position.y
	_iris.set_shader_parameter("age", t + 7.6)
	_iris.set_shader_parameter("gap", gap)
	_iris.set_shader_parameter("pupil", Vector2(7.9 - 5.6 * recoil, 12.0))
	_iris.set_shader_parameter("flare", maxf(alarm, recoil))
	_shell.material.set_shader_parameter("age", t)
	_shell.material.set_shader_parameter("alarm", alarm)
	_shell.material.set_shader_parameter("wound", recoil)
	_shell.material.set_shader_parameter("sink", sink)

func hits_pupil(origin: Vector3, direction: Vector3) -> bool:
	var radius := (_globe.mesh as SphereMesh).radius
	var offset := origin - _globe.global_position
	var along := -offset.dot(direction)
	var chord := radius * radius - offset.cross(direction).length_squared()
	if chord < 0.0 or along <= 0.0:
		return false
	var distance := along - sqrt(chord)
	var hit := _globe.to_local(origin + direction * distance)
	if distance <= 0.0 or hit.z <= 0.0:
		return false
	var gaze: Vector2 = _iris.get_shader_parameter("gaze")
	var pupil: Vector2 = _iris.get_shader_parameter("pupil")
	var gap: float = _iris.get_shader_parameter("gap")
	var p := Vector2(hit.x, hit.y) - gaze
	var lid := absf(p.y + 0.3 * sin(p.x * 0.33)) + 0.019 * hit.x * hit.x * gap / 12.6
	return lid < gap and (p / pupil).length_squared() < 1.0

func rake(at: Vector3, vertical: bool, wind: float, snap: float) -> void:
	var frame := global_basis.slerp(Basis.IDENTITY, wind)
	if vertical:
		frame = frame * Basis(Vector3.BACK, wind * PI * 0.5)
	for i in 2:
		var side := 2 * i - 1
		var out := frame.x * side
		var up := frame.y * side
		var shoulder := global_position + out * 40 - frame.z * 36
		var tip := global_position + out * 33 - frame.y * (20.0 + _sway) + frame.z * 7
		var windup := Vector3(at.x, at.y, global_position.z + 27.0) + out * 32
		tip = tip.lerp(windup, wind).lerp(at + out * 0.7, snap)
		var arm := (tip + out * 40 - shoulder) / 80.0
		_claws[i].global_transform = Transform3D(Basis(out, up, arm), tip)

func _carapace(s: int, rng: RandomNumberGenerator) -> void:
	for j in 6:
		var y := 18.0 + j * 5.4
		var z := -5.0 - j * 4.5
		_shell.grow([Vector4(0,y,z,1.3), Vector4(23*s,y+3,z,6), Vector4(39*s,y-1,z-6,9),
			Vector4(51*s,y-10,z-12,11), Vector4(55*s,y-21,z-16,9), Vector4(51*s,y-39,z-19,4),
			Vector4(38*s,y-49,z-25,0.2)], BASALT, PLATE, 0.85, 16)
		var reach := 56 + rng.randf_range(9, 29)
		_shell.grow([Vector4(33*s,y,z-8,5), Vector4(49*s,y-4,z-11,7), Vector4(58*s,y-5,z-12,4),
			Vector4(s*reach,y+5,z-16,2), Vector4(s*(reach+9),y+17,z-23,0.05)], PLATE, RIM, 0.61, 13, 0.34)
	for i in 5:
		var x := 38 + i * 5.4
		var z := -24.0 - 11.0 * i
		var y := 10.0 - 13.0 * i
		var knee := x + rng.randf_range(26, 42)
		_shell.grow([Vector4(28*s,y,z,9), Vector4(s*x,y+8,z+2,11), Vector4(s*(x+16),y+14,z,6),
			Vector4(s*knee,y+25,z-4,9), Vector4(s*(knee+8),y+17,z-5,6), Vector4(s*(knee+16),y-6,z+3,4),
			Vector4(s*(knee+17),y-32,z+9,2.4), Vector4(s*(knee+9),y-64,z+21,0.05)], BASALT, RIM, 0.85, 15, 0.94)
		_shell.grow([Vector4(s*(x+9),y+13,z,2.6), Vector4(s*knee,y+25,z+2,5.3),
			Vector4(s*(knee+8),y+41,z,0.1)], PLATE, BONE, 0.7, 11, 0.52)
	for i in 16:
		var x := rng.randf_range(7, 47)
		var y := rng.randf_range(22, 38)
		var z := 3.2 - 0.007 * (x * x + y * y)
		var size := rng.randf_range(0.9, 3.5)
		for j in 6:
			var dx := rng.randf_range(-1.5, 1.5) * size
			var dy := rng.randf_range(-0.9, 1.1) * size
			var r := rng.randf_range(0.23, 0.75) * size
			var u := (x + dx) * s
			var v := y + dy
			var h := z + rng.randf_range(0.9, 2.4) * size
			_shell.grow([Vector4(u,v,z-6,r), Vector4(u,v,h-r,1.25*r), Vector4(u,v+r,h,0.9*r),
				Vector4(u,v+r,h,0.62*r), Vector4(u,v,h-2*r,0.3*r)], PLATE, RIM, 0.95, 8)

func _gills(s: int, rng: RandomNumberGenerator) -> void:
	for i in 13:
		var x := s * (16.5 + 2.6 * i)
		var y := -28.0 + 1.83 * i
		var z := -0.008 * x * x
		_shell.grow([Vector4(x*0.91,y-7,z-17,6.1), Vector4(x,y,z-4,5.6), Vector4(x*1.04,y-7,z,3.8),
			Vector4(x*1.2,y-21,z+1,2.4), Vector4(x*1.6,y-36,z-7,0.1)], PLATE, BASALT, 0.68, 13, 0.31)
		_shell.grow([Vector4(x*0.99,y,z-3,0.1), Vector4(x*1.04,y-6,z+2,1.1),
			Vector4(x*1.2,y-19,z+3,0.44), Vector4(x*1.47,y-31,z-3,0.04)], BASALT, GILL, 0.8, 8, 0.25)
	for i in 27:
		var x := s * (2.0 + i * 1.4)
		var length := rng.randf_range(23, 76)
		var strand: Array[Vector4] = []
		var width := rng.randf_range(0.31, 1.76)
		for j in 18:
			var u := j / 17.0
			var z := -0.008 * x * x + 7.0 * sin(4.0 * u) - 6.0 * u
			var sway := sin(7.0 * u + i) * 5.0 * u
			strand.append(Vector4(x + sway, -21.0 - u * length, z, width * (1.01 - u)))
		_shell.grow(strand, PLATE, RIM, 0.74, 7, 1.0)

func _chela() -> void:
	_shell.grow([Vector4(40,0,-80,14), Vector4(60,-8,-72,9), Vector4(73,-10,-48,11),
		Vector4(72,-8,-30,10), Vector4(64,0,-16,7), Vector4(51,0,-8,7.8), Vector4(34,0,-4,8.5),
		Vector4(13,0,-1,5.8), Vector4(0,0,0,3.8), Vector4(-2,0,1,0.1)], BASALT, PLATE, 0.83, 24)
	for s: int in [-1, 1]:
		_shell.grow([Vector4(66,s*3,-19,7), Vector4(53,s*5,-8,5), Vector4(38,s*5,1,4.6),
			Vector4(24,s*4,2,3.1), Vector4(11,s*3,3,1.74), Vector4(-1,s*2,4,0.08)], PLATE, BONE, 0.73, 15)
		for j in 20:
			var x := 1.5 + 2.46 * j
			var y := s * (1.7 + 0.061 * x)
			var z := 3.0 - x * x * 0.0037
			var length := 3.6 + 2.7 * absf(sin(0.91 * j))
			_shell.grow([Vector4(x+1,y,z-3,2.1), Vector4(x,y,z+1,1.61),
				Vector4(x-1,y*1.1,z+length*0.72,0.8), Vector4(x-2.7,y*0.87,z+length,0.02)], MUSCLE, BONE, 0.69, 9)
	for i in 9:
		var x := 12.0 + i * 5.2
		var z := 6.3 - x * x * 0.0044
		_shell.grow([Vector4(x+4,0,z-2,2.0), Vector4(x,0,z,1.5), Vector4(x-4,0,z+1.6,0.1)], BASALT, GILL, 0.79, 10)
