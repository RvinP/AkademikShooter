extends "res://thurible_cast.gd"

const GLASS := 8
var _light: Color
var _muzzle: Vector3

func stock() -> ArrayMesh:
	_receiver()
	_gauntlets()
	_tube(Vector3(0, -39, -420), Vector3(0, -43, -207), 23, LEATHER, 6)
	_turn([Vector2(0, -445), Vector2(38, -445), Vector2(45, -435), Vector2(45, -238), Vector2(57, -215)], SOOT, 1, 16)
	for z in [-426, -296, -241]:
		_rim(46, z, 6, BRONZE)
		_rim(49, z+3, 3, BRASS)
	generate_normals()
	return commit()

func forge(index: int) -> Dictionary:
	match index:
		1: _volley()
		2: _lance()
		3: _mortar()
		4: _reaper()
		5: _choir()
		6: _star()
		7: _organ()
		_: assert(false, "Unknown weapon index")
	generate_normals()
	return {mesh = commit(), muzzle = _muzzle, light = _light}

func _band(frame: Transform3D, r: float, w: float, tint: Color, finish := 3) -> void:
	_turn([Vector2(r-w, -w), Vector2(r, -w), Vector2(r+w, 0), Vector2(r, w), Vector2(r-w, w), Vector2(r-w, -w)], tint, finish, 24, frame)

func _quill(a: Vector3, b: Vector3, width: float, tint: Color, finish := 3) -> void:
	var z := a.direction_to(b)
	var x := z.cross(Vector3.BACK).normalized()
	var frame := Transform3D(Basis(x, z.cross(x), z), a).scaled_local(Vector3(width, width*0.49, a.distance_to(b)))
	set_smooth_group(-1)
	_turn([Vector2(0, 0), Vector2(1, 0.31), Vector2(0.74, 0.68), Vector2(0, 1)], tint, finish, 4, frame)
	set_smooth_group(0)

func _cell(at: Vector3, metal: Color, rings: int) -> void:
	var cell := Transform3D(Basis.IDENTITY, at)
	_turn([Vector2(10, -85), Vector2(17, -63), Vector2(17, 63), Vector2(10, 85)], _light, GLASS, 16, cell)
	for side in [-1, 1]:
		var cap: Vector3 = at + Vector3.BACK*(side*73)
		_tube(cap - 15*Vector3.BACK, cap + 15*Vector3.BACK, 23, metal, 3, 20)
		_tube(cap - side*Vector3.BACK*13, cap - side*Vector3.BACK*18, 19, SOOT, 1, 20)
		_tube(cap, Vector3(0, 28, cap.z), 14, IRON, 1)
		_band(Transform3D(Basis.IDENTITY, cap), 22, 4, BRONZE)
	_tube(at + Vector3.BACK*87, at + Vector3.BACK*93, 16, IRON, 2, 8)
	_screw(Transform3D(Basis.IDENTITY, at + Vector3.BACK*93), 7)
	for i in rings:
		_band(cell.translated_local(Vector3.BACK*lerpf(-56, 56, float(i+1)/(rings+1))), 18, 3, metal)
	for i in 4:
		var rib := at + Vector3.UP.rotated(Vector3.BACK, PI*0.5*i)*19
		_tube(rib - 64*Vector3.BACK, rib + 64*Vector3.BACK, 2.1, STEEL, 2, 6)

func _volley() -> void:
	_light = Color("ffcf5a")
	_muzzle = Vector3(0, 34, -752)
	for i in 7:
		var spoke := Vector3.UP.rotated(Vector3.BACK, i*TAU/6) if i else Vector3.ZERO
		var a := _muzzle + 52*spoke
		var b := Vector3(0, 34, -277) + 40*spoke
		var barrel := Transform3D(Basis(Quaternion(Vector3.BACK, a.direction_to(b))), a)
		_turn([Vector2(13, 0), Vector2(19, 0), Vector2(22, 4), Vector2(22, 53), Vector2(17, 61), Vector2(17, 402), Vector2(20, 410), Vector2(20, 475), Vector2(0, 475)], IRON, 2, 12, barrel)
		for z in [8, 44, 395, 440]:
			_band(barrel.translated_local(Vector3.BACK*z), 18 if z == 395 else 22, 3, BRASS)
		_band(barrel.translated_local(Vector3.BACK*85), 18, 4, _light, GLOW)
		_tube(barrel*Vector3(0, 17, 91), barrel*Vector3(0, 17, 392), 3, _light, GLOW, 6)
		_tube(b, b+Vector3.BACK*6, 14, BRASS)
		_tube(b+Vector3.BACK*5, b+Vector3.BACK*8, 6, _light, GLOW)
	for z in [-615, -467, -327]:
		var clamp_ring := Transform3D(Basis.IDENTITY, Vector3(0, 34, z))
		_band(clamp_ring, 65 if z < -550 else 61, 8, BRONZE)
		_band(clamp_ring, 72 if z < -550 else 68, 3, BRASS)
	_box(Vector3(-66, 4, -85), Vector3(22, 58, 210), SOOT)
	for i in 7:
		var shell := Vector3(-78, 4, -175 + 30*i)
		_tube(shell-Vector3.UP*35, shell+Vector3.UP*30, 13, RED, 1)
		_tube(shell+Vector3.UP*19, shell+Vector3.UP*37, 14, BRASS)
		_tube(shell+Vector3.UP*36, shell+Vector3.UP*39, 6, _light, GLOW)
	_cell(Vector3(0, 65, -105), BRONZE, 2)

func _lance() -> void:
	_light = Color("33faff")
	_muzzle = Vector3(0, 80, -814)
	for side in [-1, 1]:
		var heel := Vector3(25*side, 33, -240)
		var elbow := Vector3(85*side, 73, -472)
		var tip: Vector3 = _muzzle + Vector3.RIGHT*(43*side)
		_tube(heel, elbow, 20, IRON, 2)
		_tube(heel+Vector3.UP*19, elbow+Vector3.UP*19, 4, _light, GLASS)
		var tine := Transform3D(Basis(Quaternion(Vector3.BACK, tip.direction_to(elbow))), tip)
		_turn([Vector2(0, 0), Vector2(12, 57), Vector2(9, 93), Vector2(12, 183), Vector2(20, 223), Vector2(20, 346), Vector2(0, 357)], STEEL, 2, 8, tine)
		for i in 8:
			_band(tine.translated_local(Vector3.BACK*(205 + 18*i)), 23, 6, COPPER)
		for z in [63, 85, 190, 349]:
			_band(tine.translated_local(Vector3.BACK*z), 14 if z < 100 else 18, 5, _light, GLASS)
		_tube(tip+Vector3.UP*8+Vector3.BACK*32, elbow+Vector3.UP*18, 4, _light, GLASS)
		_cell(Vector3(side*39, 56, -92), COPPER, 6)
	var arc := Vector3(-52, 83, -744)
	for next in [Vector3(-19, 101, -734), Vector3(-27, 74, -728), Vector3(15, 88, -743), Vector3(10, 63, -736), Vector3(52, 82, -744)]:
		_tube(arc, next, 3, _light, GLASS, 6)
		arc = next

func _mortar() -> void:
	_light = Color("ff6419")
	_muzzle = Vector3(0, 52, -600)
	var bell := Transform3D(Basis(Vector3.RIGHT, 0.14), _muzzle)
	_turn([Vector2(61, 0), Vector2(91, 0), Vector2(99, 13), Vector2(97, 39), Vector2(77, 74), Vector2(67, 137), Vector2(73, 194), Vector2(53, 304), Vector2(0, 322)], SOOT, 1, 24, bell)
	for z in [13, 35, 198, 225]:
		_band(bell.translated_local(Vector3.BACK*z), 98 if z < 40 else 72, 7, BRASS)
	for z in [64, 87, 125, 163, 183]:
		_band(bell.translated_local(Vector3.BACK*z), 80 if z < 100 else 73, 6, _light, GLOW)
	for i in 12:
		var rib := bell.rotated_local(Vector3.BACK, TAU*i/12)
		_tube(rib*Vector3(0, 91, 23), rib*Vector3(0, 76, 195), 10, BRONZE, 3, 6)
	var sun := Transform3D(Basis(Vector3.UP, -0.35), Vector3(0, 91, -287))
	_tube(sun.origin - 65*Vector3.UP, sun.origin, 23, BRONZE)
	for i in 16:
		var ray := sun.rotated_local(Vector3.BACK, TAU*i/16)
		_quill(ray*Vector3(0, 33, 0), ray*Vector3(0, 84 if i%2 == 0 else 66, 0), 9, BRASS)
	_band(sun, 43, 7, BRASS)
	_turn([Vector2(0, -22), Vector2(38, 0), Vector2(32, 13), Vector2(17, 21), Vector2(0, 23)], _light, GLOW, 24, sun)
	_band(sun.translated_local(Vector3.BACK*13), 29, 3, EDGE, GLOW)
	for i in 8:
		var z := -191 + i*23
		_box(Vector3(0, 62, z), Vector3(69, 14, 11), COPPER, 3)
		_box(Vector3(0, 60, z+11), Vector3(53, 8, 6), _light, GLOW)
	_cell(Vector3(-76, 1, -92), COPPER, 5)

func _reaper() -> void:
	_light = Color("ff1747")
	_muzzle = Vector3(0, 57, -535)
	_tube(Vector3(0, 21, -515), Vector3(0, 21, -210), 32, RED, 1)
	for side in [-1, 1]:
		var p := Vector3(34*side, 61, -453)
		_quill(p, Vector3(side*135, 101, -662), 23, STEEL, 2)
		_tube(p, Vector3(side*10, 58, -22), 6, _light, GLASS)
		_tube(p+Vector3.UP*8, Vector3(side*15, 69, -25), 6, SOOT, 2)
	const PROFILE := [Vector2(0, 0), Vector2(23, 16), Vector2(51, 8), Vector2(65, 0)]
	const FACE := [-4, -3, -2, -3, -1, -2]
	var tints := [STEEL, RED, _light]
	for layer in 3:
		set_color(tints[layer].srgb_to_linear())
		set_uv2(Vector2(GLASS if layer == 2 else 2, 0.65))
		for i in 41:
			var angle := PI*(i/40.0 - 0.5)
			var edge := Vector3(250*sin(angle), 170 - 145*cos(angle) + 47*sin(angle), -496)
			var bevel := Vector3(-sin(angle), cos(angle), 0)
			for j in 2:
				var ridge: Vector2 = PROFILE[layer+j]
				set_uv(Vector2(i/40.0, ridge.x/65))
				add_vertex(edge + (bevel*ridge.x + Vector3.BACK*ridge.y)*cos(angle))
				_count += 1
			if i:
				for k in FACE:
					add_index(_count+k)
	_band(Transform3D(Basis.IDENTITY, Vector3(0, 60, -466)), 37, 7, BRASS)
	_quill(Vector3(0, 19, -445), Vector3(0, 119, -445), 23, _light, GLASS)
	_cell(Vector3(-69, 13, -105), SOOT, 1)

func _choir() -> void:
	_light = Color("c18aff")
	_muzzle = Vector3(0, 69, -655)
	_tube(_muzzle, Vector3(0, 29, -247), 22, BRASS)
	for side in [-1, 1]:
		var root := Vector3(16*side, 34, -404)
		for i in 6:
			var socket := root + Vector3(13*side*i, i*3, 0)
			var tip := Vector3(side*(78 + 27*i), 215 - i*25, -525 + 12*i)
			_quill(socket, tip, 23, BRASS if i%2 == 0 else EDGE)
			_quill(socket + Vector3.BACK*11, tip.lerp(socket, 0.17) + Vector3.BACK*9, 8, _light, GLASS)
		_tube(root, Vector3(side*97, 57, -398), 9, BRASS)
		_quill(Vector3(0, 58, -178), Vector3(65*side, 81, -20), 17, BRASS)
	var halo := Transform3D(Basis(Vector3.UP, -0.33), Vector3(0, 124, -382))
	_band(halo, 64, 4, BRASS)
	_band(halo, 54, 2, _light, GLASS)
	for i in range(-2, 3):
		var p := halo*Vector3(19*i, 0, 0)
		var h := sqrt(64*64 - 19*19*i*i)
		_tube(p-Vector3.UP*h, p+Vector3.UP*h, 1.8, _light, GLASS, 6)
	_quill(Vector3(0, 62, -364), Vector3(0, 181, -364), 24, _light, GLASS)
	_cell(Vector3(0, 67, -93), BRASS, 3)

func _star() -> void:
	_light = Color("89cdff")
	_muzzle = Vector3(0, 84, -717)
	var heart := Vector3(0, 98, -389)
	var orbit := Transform3D(Basis(Vector3.UP, -0.38), heart)
	for side in [-1, 1]:
		var a: Vector3 = _muzzle + Vector3.RIGHT*side*53
		var b := Vector3(side*84, 36, -340)
		_tube(a, b, 17, SOOT, 2)
		_tube(a+Vector3.UP*16, b+Vector3.UP*16, 5, _light, GLASS)
		_tube(b, Vector3(side*36, 16, -205), 15, STEEL, 2)
		_cell(Vector3(side*63, 31, -105), STEEL, 2)
	var sphere: Array[Vector2] = []
	for i in 21:
		sphere.append(Vector2(sin(PI*i/20), -cos(PI*i/20))*48)
	_turn(sphere, Color("010414"), GLASS, 40, orbit)
	_band(orbit, 50, 3, _light, GLASS)
	_band(orbit, 85, 6, STEEL, 2)
	_band(orbit, 77, 2, Color.WHITE, GLASS)
	for i in 8:
		var ray := orbit.rotated_local(Vector3.BACK, TAU*i/8)
		_quill(ray*Vector3(0, 72, 0), ray*Vector3(0, 126 if i%2 == 0 else 106, 0), 9, _light, GLASS)
	var disc := orbit.rotated_local(Vector3.BACK, 0.34).rotated_local(Vector3.RIGHT, 1.28)
	_band(disc, 101, 5, _light, GLASS)
	_band(disc, 88, 2, Color.WHITE, GLASS)
	_band(disc, 118, 2, _light, GLASS)
	for i in 5:
		var z := -204 + i*38
		_rim(61, z, 6, SOOT, 2)
		_rim(63, z+6, 2, _light, GLASS)

func _organ() -> void:
	_light = Color("ffdd75")
	_muzzle = Vector3(0, 42, -693)
	_box(Vector3(0, 27, -374), Vector3(319, 54, 69), BRONZE, 3)
	for i in range(-4, 5):
		var h := 91 + absi(i)*27
		var pipe := Transform3D(Basis(Vector3.RIGHT, -1.23), Vector3(i*35, 44, -371))
		_turn([Vector2(6, -13), Vector2(15, 21), Vector2(15, h-33), Vector2(17, h-11), Vector2(17, h), Vector2(13, h)], BRASS, 3, 16, pipe)
		_turn([Vector2(13, h), Vector2(12, h-24), Vector2(0, h-24)], SOOT, 1, 16, pipe)
		_band(pipe.translated_local(Vector3.BACK*(h-5)), 17, 2, EDGE)
		_band(pipe.translated_local(Vector3.BACK*19), 15, 3, BRONZE)
		_plate(pipe.translated_local(Vector3(0, -14, 42)), Vector3(15, 4, 16), SOOT)
		_plate(pipe.translated_local(Vector3(0, -16, 39)), Vector3(14, 2, 4), _light, GLOW)
		for j in [-1, 1]:
			_tube(pipe*Vector3(9*j, -11, 57), pipe*Vector3(9*j, -11, h-8), 2, EDGE, 3, 6)
	for i in range(-2, 3):
		var horn := Transform3D(Basis.IDENTITY, _muzzle + Vector3.RIGHT*53*i)
		_turn([Vector2(17, 0), Vector2(25, 0), Vector2(26, 8), Vector2(17, 54), Vector2(14, 127), Vector2(18, 287)], BRASS, 3, 16, horn)
		_band(horn.translated_local(Vector3.BACK*18), 23, 3, _light, GLOW)
		_tube(Vector3(i*54, 27, -359), Vector3(i*23, 35, -181), 10, COPPER)
	_box(Vector3(0, 60, -101), Vector3(83, 12, 211), SOOT)
	for i in 10:
		var z := -193 + 20*i
		_box(Vector3(0, 69, z), Vector3(72, 8, 18), Color("d7c4a0"), INK)
		if i%7 not in [2, 6]:
			_box(Vector3(16, 77, z+10), Vector3(44, 9, 9), SOOT, 2)
	_cell(Vector3(-73, 4, -95), BRASS, 3)
