extends "res://flood_relic.gd"

const MUZZLE := Vector3(0, 0, -664)
const DIAL := Transform3D(Basis(Vector3(0.707107, 0, 0.707107), Vector3(0.212132, 0.953939, -0.212132), Vector3(-0.674537, 0.3, 0.674537)), Vector3(68, 73, -25))
const SOOT := Color("1c1b21")
const IRON := Color("353942")
const STEEL := Color("767c82")
const COPPER := Color("bd6136")
const LEATHER := Color("39292a")
const HIDE := Color("584039")
const RED := Color("9c2522")
const FIRE := Color("ff9729")

func rifle() -> ArrayMesh:
	_barrel()
	_receiver()
	_vessel()
	_manometer()
	_gauntlets()
	generate_normals()
	return commit()

func _tube(a: Vector3, b: Vector3, r: float, tint: Color, finish := 3, sides := 12) -> void:
	var frame := Transform3D(Basis(Quaternion(Vector3.BACK, a.direction_to(b))), a)
	var h := a.distance_to(b)
	var lip := minf(0.16*r, 0.28*h)
	_turn([Vector2(0, 0), Vector2(r-lip, 0), Vector2(r, lip), Vector2(r, h-lip), Vector2(r-lip, h), Vector2(0, h)], tint, finish, sides, frame)

func _plate(frame: Transform3D, size: Vector3, tint: Color, finish := 1) -> void:
	var body := frame.scaled_local(size).rotated_local(Vector3.BACK, PI/4)
	set_smooth_group(-1)
	_turn([Vector2(0, -0.5), Vector2(0.7071, -0.5), Vector2(0.7071, 0.5), Vector2(0, 0.5)], tint, finish, 4, body)
	set_smooth_group(0)

func _box(center: Vector3, size: Vector3, tint: Color, finish := 1) -> void:
	_plate(Transform3D(Basis.IDENTITY, center), size, tint, finish)

func _barrel() -> void:
	_turn([Vector2(21, MUZZLE.z), Vector2(34, MUZZLE.z), Vector2(39, -658), Vector2(40, -618), Vector2(35, -610), Vector2(29, -603), Vector2(29, -423), Vector2(38, -400)], IRON, 1)
	_rim(38, -654, 3.5, STEEL, 2)
	_rim(39, -620, 3.5, BRONZE)
	for z in [-596, -586, -576, -566]:
		_rim(31, z, 4.5, STEEL, 1)
	_turn([Vector2(27, -548), Vector2(39, -546), Vector2(42, -541), Vector2(42, -427), Vector2(47, -412), Vector2(46, -223), Vector2(54, -215)], SOOT, 1)
	for i in 12:
		var rail := Transform3D(Basis(Vector3.BACK, TAU*i/12), Vector3.ZERO)
		_plate(rail.translated_local(Vector3(0, 41, -481)), Vector3(12, 6, 100), IRON, 2)
		for j in 3:
			_plate(rail.translated_local(Vector3(0, 39, -518 + 34*j)), Vector3(20, 6, 9), IRON)
	for z in [-539, -424, -270, -244]:
		_rim(44 if z < -430 else 48, z, 6, BRONZE)
		_rim(47 if z < -430 else 51, z+2, 2.5, BRASS)
	_tube(Vector3(0, -35, -538), Vector3(0, -52, -197), 22, IRON, 1)
	_tube(Vector3(-33, -19, -541), Vector3(-49, -30, -240), 7, COPPER)
	_box(Vector3(0, 47, -534), Vector3(32, 13, 30), IRON)
	_box(Vector3(0, 62, -534), Vector3(7, 24, 9), SOOT)
	_box(Vector3(0, 74, -534), Vector3(5, 6, 10), FIRE, GLOW)
	for side in [-1, 1]:
		_tube(Vector3(side*12, 48, -534), Vector3(side*17, 81, -534), 4, BRASS, 3, 8)
		_box(Vector3(side*18, 59, -250), Vector3(18, 30, 21), SOOT)
		_box(Vector3(side*18, 72, -250), Vector3(19, 5, 22), BRASS, 3)
		_box(Vector3(side*15, 65, -239), Vector3(6, 4, 2), EDGE, GLOW)

func _receiver() -> void:
	var shell := Transform3D(Basis.from_scale(Vector3(67, 59, 1)), Vector3.ZERO).rotated_local(Vector3.BACK, PI/8)
	set_smooth_group(-1)
	_turn([Vector2(0, -230), Vector2(0.83, -230), Vector2(1, -216), Vector2(1, 96), Vector2(0.89, 113), Vector2(0.89, 165)], IRON, 1, 8, shell)
	for z in [-215, -205, 48, 94]:
		_turn([Vector2(0.99, z-6), Vector2(1.055, z-3), Vector2(1.065, z+3), Vector2(0.99, z+7)], BRASS if z != -205 else BRONZE, 3, 8, shell)
	set_smooth_group(0)
	_box(Vector3(0, 55, -102), Vector3(39, 3, 198), SOOT)
	for side in [-1, 1]:
		_tube(Vector3(21*side, 56, -206), Vector3(21*side, 56, 48), 5, BRASS)
		_tube(Vector3(29*side, 51, -206), Vector3(29*side, 51, 49), 4, STEEL, 2)
		_box(Vector3(22*side, 56, 85), Vector3(6, 6, 73), BRONZE, 3)
	_tube(Vector3(0, 53, -205), Vector3(0, 53, -12), 10, STEEL, 2)
	for i in 7:
		_box(Vector3(0, 58, 2 + i*6), Vector3(34, 6, 3.5), BRASS if i == 0 else IRON)
	var slope := Basis(Vector3.BACK, 0.85)
	var inlay := Transform3D(slope, Vector3(-43, 39, 0))
	_plate(inlay.translated_local(Vector3(0, 1, -80)), Vector3(38, 6, 238), SOOT)
	for x in [-18, 18]:
		_plate(inlay.translated_local(Vector3(x, 4, -80)), Vector3(2, 3, 238), BRASS, 3)
	for i in 7:
		var socket := inlay.translated_local(Vector3(0, 4, -181 + 32*i))
		for side in [-1, 1]:
			var arm := socket.translated_local(Vector3(side*6, 1, 0)).rotated_local(Vector3.UP, side*0.49)
			_plate(arm, Vector3(3, 3, 28), BRASS, 3)
		_tube(socket.origin, socket.origin + 4*slope.y, 4.7, COPPER, 3, 8)
	for z in [-191, -22, 17, 71]:
		for y in [-16, 15]:
			_tube(Vector3(-61, y, z), Vector3(-68, y, z), 7, BRASS, 3, 6)
			_box(Vector3(-68, y, z), Vector3(2, 2, 8), SOOT)
	_tube(Vector3(-53, -27, -222), Vector3(-57, -31, 74), 6, COPPER)
	_tube(Vector3(-56, -33, -218), Vector3(-47, -43, -257), 6, COPPER)
	_tube(Vector3(-53, -27, -220), Vector3(-53, -27, -196), 9, BRASS, 3, 8)
	_tube(Vector3(0, -44, -80), Vector3(0, -171, -32), 32, LEATHER, 6)
	_box(Vector3(0, -81, -137), Vector3(17, 66, 12), BRONZE, 3)
	_box(Vector3(0, -110, -102), Vector3(18, 9, 75), BRASS, 3)
	_tube(Vector3(0, -51, -106), Vector3(0, -89, -100), 5, STEEL, 2)

func _vessel() -> void:
	var frame := Transform3D(Basis.IDENTITY, Vector3(-79, 3, -120))
	_turn([Vector2(12, -67), Vector2(17, -55), Vector2(17, 55), Vector2(12, 67)], FIRE, GLOW, 24, frame)
	for side in [-1, 1]:
		var cap := frame.translated_local(Vector3(0, 0, side*62))
		_tube(cap.origin - 3*Vector3.RIGHT, cap.origin + 26*Vector3.RIGHT, 15, BRONZE)
		_turn([Vector2(0, -13), Vector2(17, -13), Vector2(21, -9), Vector2(22, -5), Vector2(22, 5), Vector2(21, 9), Vector2(17, 13), Vector2(0, 13)], BRASS, 3, 16, cap)
		_turn([Vector2(21, -4), Vector2(24, -2), Vector2(24, 2), Vector2(21, 4)], BRONZE, 3, 16, cap)
	for i in 5:
		var p := frame.origin + Vector3.UP.rotated(Vector3.BACK, TAU*i/5)*19
		_tube(p + Vector3.FORWARD*55, p + Vector3.BACK*55, 2.1, BRASS, 3, 8)
	for z in [-145, -95]:
		_turn([Vector2(17, -2), Vector2(20, 0), Vector2(17, 2)], BRONZE, 3, 20, Transform3D(Basis.IDENTITY, Vector3(-79, 3, z)))
	_tube(Vector3(-79, 3, -50), Vector3(-79, 3, 26), 8, COPPER)
	_tube(Vector3(-79, 3, 20), Vector3(-50, 3, 44), 8, COPPER)
	_tube(Vector3(-79, 3, 9), Vector3(-79, 3, 28), 11, BRASS, 3, 8)

func _manometer() -> void:
	_tube(Vector3(47, 19, -31), DIAL.origin, 19, BRONZE, 3, 10)
	_tube(Vector3(88, 52, -56), Vector3(88, 13, -107), 8, COPPER)
	_tube(Vector3(88, 13, -107), Vector3(51, 13, -109), 8, COPPER)
	_turn([Vector2(0, -31), Vector2(32, -31), Vector2(45, -19), Vector2(47, -14), Vector2(47, -6), Vector2(41, 0), Vector2(0, 0)], BRONZE, 3, 40, DIAL)
	_turn([Vector2(43, -8), Vector2(49, -6), Vector2(49, 1), Vector2(45, 5), Vector2(41, 5), Vector2(39, 2), Vector2(39, -4)], BRASS, 3, 48, DIAL)
	_turn([Vector2(46, 4), Vector2(45, 6), Vector2(44, 5)], EDGE, 3, 48, DIAL)
	_turn([Vector2(39, 0), Vector2(40, 4), Vector2(38, 4), Vector2(37, 1)], SOOT, 1, 48, DIAL)
	_turn([Vector2(38, 0.4), Vector2(0, 0.4)], Color("ffe2a1"), 8, 48, DIAL)
	for i in 33:
		var mark := DIAL.rotated_local(Vector3.BACK, 2.16 - 4.32*i/32)
		var major := i%4 == 0
		var ink := RED if i >= 25 else SOOT
		_plate(mark.translated_local(Vector3(0, 31 if major else 33, 0.85)), Vector3(2 if major else 1, 9 if major else 5, 0.5), ink, 8)
		if major:
			_plate(mark.translated_local(Vector3(0, 22, 0.85)), Vector3(3, 3, 0.5), ink, 8)
	for i in 8:
		var stud := DIAL.rotated_local(Vector3.BACK, TAU*i/8).translated_local(Vector3(0, 43, 5))
		_tube(stud.origin, stud.origin + 2*stud.basis.z, 2, BRONZE, 3, 6)
	for x in [-1, 1]:
		_plate(DIAL.translated_local(Vector3(-5 + 2*x, -21, 1)).rotated_local(Vector3.BACK, -0.38*x), Vector3(1.6, 10, 0.5), BRONZE, 8)
		_plate(DIAL.translated_local(Vector3(5 + 2*x, -21, 1)), Vector3(1.6, 10, 0.5), BRONZE, 8)

func needle() -> ArrayMesh:
	_box(Vector3(0, 10, 2), Vector3(2.5, 43, 1), RED, 8)
	_box(Vector3(0, -6, 2), Vector3(5, 12, 1.5), SOOT, 8)
	_tube(Vector3.ZERO, Vector3.BACK*4, 6, BRONZE)
	_tube(Vector3.BACK*4, Vector3.BACK*5, 3, EDGE)
	generate_normals()
	return commit()

func bolt() -> ArrayMesh:
	var rail := Transform3D(Basis.IDENTITY, Vector3(0, 56, -154))
	_turn([Vector2(0, -43), Vector2(13, -43), Vector2(17, -39), Vector2(17, 29), Vector2(14, 33), Vector2(0, 33)], STEEL, 2, 16, rail)
	for z in [-183, -176, -169, -129]:
		_turn([Vector2(16, z-2), Vector2(18, z), Vector2(16, z+2)], BRONZE, 3, 16, Transform3D(Basis.IDENTITY, Vector3.UP*56))
	_tube(Vector3(0, 60, -145), Vector3(-50, 78, -145), 7, STEEL, 2)
	_tube(Vector3(-41, 75, -145), Vector3(-63, 83, -145), 13, BRASS, 3, 10)
	_tube(Vector3(-46, 77, -145), Vector3(-58, 81, -145), 14, SOOT, 1, 10)
	generate_normals()
	return commit()

func _pad(a: Vector3, b: Vector3, r: float, tint: Color) -> void:
	var frame := Transform3D(Basis(Quaternion(Vector3.BACK, a.direction_to(b))), a)
	var h := a.distance_to(b)
	_turn([Vector2(0, -0.65*r), Vector2(0.76*r, -0.44*r), Vector2(r, 0), Vector2(0.93*r, 0.53*h), Vector2(0.97*r, h), Vector2(0.74*r, h+0.46*r), Vector2(0, h+0.66*r)], tint, 6, 12, frame)

func _sleeve(wrist: Vector3, elbow: Vector3) -> void:
	var frame := Transform3D(Basis(Quaternion(Vector3.BACK, wrist.direction_to(elbow))), wrist)
	_turn([Vector2(31, -31), Vector2(40, -8), Vector2(43, 19), Vector2(53, 24), Vector2(56, 33), Vector2(54, 59), Vector2(59, 73), Vector2(52, 80), Vector2(66, 102), Vector2(57, 110), Vector2(69, 117), Vector2(72, 157), Vector2(67, 172), Vector2(80, 196), Vector2(88, wrist.distance_to(elbow))], SOOT, 7, 16, frame)
	_turn([Vector2(46, 8), Vector2(58, 12), Vector2(61, 43), Vector2(58, 58)], LEATHER, 6, 16, frame)
	for z in [13, 51]:
		_turn([Vector2(57, z-5), Vector2(63, z-3), Vector2(63, z+3), Vector2(58, z+5)], BRASS, 3, 16, frame)
	for i in 12:
		var band := frame.rotated_local(Vector3.BACK, i*TAU/12).translated_local(Vector3(0, 58, 31))
		_tube(band.origin, band.origin + 5*band.basis.y, 5, BRONZE, 3, 8)

func _gauntlets() -> void:
	var left := Vector3(-103, -105, -310)
	_sleeve(left, Vector3(-525, -240, 2))
	_pad(left, Vector3(-55, -64, -353), 43, LEATHER)
	_pad(Vector3(-67, -46, -313), Vector3(-65, -17, -367), 23, LEATHER)
	_pad(Vector3(-65, -18, -362), Vector3(-55, 12, -405), 19, HIDE)
	_tube(Vector3(-65, -16, -367), Vector3(-64, -13, -371), 20, SOOT, 6)
	_tube(Vector3(-81, -11, -364), Vector3(-71, 13, -400), 2, BRONZE, 6, 6)
	for i in 4:
		var z := -394 + i*26
		var finger := Vector3(-52, -72 - i*3, z)
		var joint := Vector3(25, -77 + i*3, z-3)
		_pad(finger, joint, 14, HIDE if i%2 else LEATHER)
		_pad(joint, Vector3(52, -31, z-6), 13.5, LEATHER)
		_pad(Vector3(52, -32, z-6), Vector3(46, 3 - 6*i, z-11), 12, HIDE)
		_pad(finger + Vector3(-28, -1, 0), finger, 14, LEATHER)
		_tube(finger - Vector3(29, 0, 0), finger - Vector3(23, 0, 0), 14.5, HIDE, 6)
	var right := Vector3(68, -99, -13)
	_sleeve(right, Vector3(310, -216, 116))
	_pad(right, Vector3(39, -95, -68), 42, LEATHER)
	_pad(Vector3(30, -72, -34), Vector3(-32, -71, -44), 20, LEATHER)
	_pad(Vector3(-32, -71, -44), Vector3(-48, -63, -87), 17, HIDE)
	_pad(Vector3(34, -76, -87), Vector3(-8, -81, -117), 12, HIDE)
	_pad(Vector3(-8, -81, -117), Vector3(-27, -79, -100), 11, LEATHER)
	for i in 3:
		var grip := Vector3(0, -103 - 23*i, -66 + 8*i)
		_pad(grip + Vector3(41, 0, 13), grip + Vector3(24, 0, -30), 13, LEATHER)
		_pad(grip + Vector3(24, 0, -30), grip + Vector3(-23, 0, -29), 13, HIDE)
		_pad(grip + Vector3(-23, 0, -29), grip + Vector3(-33, 0, -5), 12, LEATHER)
