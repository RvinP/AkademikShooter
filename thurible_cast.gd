extends "res://flood_relic.gd"

const MUZZLE := Vector3(0, 0, -664)
const DIAL := Transform3D(Basis(Vector3(0.707107, 0, 0.707107), Vector3(0.212132, 0.953939, -0.212132), Vector3(-0.674537, 0.3, 0.674537)), Vector3(62, 84, -33))
const DIAL_FACE := 9
const INK := 10
const SOOT := Color("202023")
const IRON := Color("3b4146")
const STEEL := Color("818688")
const COPPER := Color("a9603e")
const LEATHER := Color("47302b")
const HIDE := Color("614436")
const RED := Color("9c2522")
const FIRE := Color("ff9729")

func rifle() -> ArrayMesh:
	_barrel()
	_receiver()
	for i in 12:
		var frame := Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0, 54, -118 + 9*i))
		_turn([Vector2(9, -3), Vector2(12, -1), Vector2(12, 1), Vector2(9, 3)], STEEL, 2, 16, frame)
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

func _screw(seat: Transform3D, r: float) -> void:
	_turn([Vector2(0, -1), Vector2(r*1.25, 0), Vector2(r*1.22, 0.7), Vector2(0, 0.7)], SOOT, 1, 12, seat)
	_turn([Vector2(r, 0.6), Vector2(r, 1.3), Vector2(0.8*r, 2), Vector2(0, 2)], STEEL, 2, 12, seat)
	_plate(seat.translated_local(Vector3.BACK*2), Vector3(r*1.68, r*0.31, 0.4), SOOT, INK)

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
	for i in 5:
		var shroud := Transform3D(Basis(Vector3.BACK, 0.51*i), Vector3.ZERO)
		_plate(shroud.translated_local(Vector3(0, 46, -349)), Vector3(15, 3, 117), IRON)
		for j in 5:
			_plate(shroud.translated_local(Vector3(0, 48, -395+23*j)), Vector3(8, 2, 16), SOOT, INK)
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
		_box(Vector3(22*side, 54, -78), Vector3(11, 9, 249), SOOT)
		_tube(Vector3(21*side, 59, -206), Vector3(21*side, 59, 48), 3, STEEL, 2)
		_tube(Vector3(29*side, 51, -206), Vector3(29*side, 51, 49), 2, BRASS)
		_box(Vector3(22*side, 56, 85), Vector3(6, 6, 73), BRONZE, 3)
	_tube(Vector3(0, 54, -205), Vector3(0, 54, -12), 9, IRON, 2)
	for i in 7:
		_box(Vector3(0, 58, 2 + i*6), Vector3(34, 6, 3.5), BRASS if i == 0 else IRON)
	var slope := Basis(Vector3.BACK, 0.85)
	var inlay := Transform3D(slope, Vector3(-43, 39, 0))
	_plate(inlay.translated_local(Vector3(0, 1, -80)), Vector3(38, 6, 238), SOOT)
	for x in [-18, 18]:
		_plate(inlay.translated_local(Vector3(x, 4, -80)), Vector3(2, 2, 238), BRONZE, 3)
	for i in 6:
		var fin := inlay.translated_local(Vector3(0, 4, -167 + 16*i)).rotated_local(Vector3.UP, 0.32)
		_plate(fin, Vector3(27, 1, 9), Color("0d0d0d"), INK)
		_plate(fin.translated_local(Vector3(0, 1, 4)), Vector3(28, 2, 3), IRON, 2)
	var lock := inlay.translated_local(Vector3(0, 5, -31))
	_plate(lock, Vector3(30, 4, 79), IRON, 2)
	_plate(lock.translated_local(Vector3(0, 2, 0)), Vector3(26, 1, 75), SOOT)
	_plate(lock.translated_local(Vector3(0, 3, 0)), Vector3(3, 1, 48), BRASS, 3)
	_plate(lock.translated_local(Vector3(0, 3, -9)), Vector3(18, 1.2, 3), BRASS, 3)
	for z in [-188, -62, 0, 24]:
		var seat := inlay.translated_local(Vector3(0, 6.5 if z in [-62, 0] else 4, z))
		_screw(seat.rotated_local(Vector3.RIGHT, -PI/2).rotated_local(Vector3.BACK, z*0.4), 4.5)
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
	_turn([Vector2(12, -67), Vector2(17, -55), Vector2(17, 55), Vector2(12, 67)], FIRE, 12, 32, frame)
	for side in [-1, 1]:
		var cap := frame.translated_local(Vector3(0, 0, side*62))
		_tube(cap.origin - 3*Vector3.RIGHT, cap.origin + 26*Vector3.RIGHT, 15, BRONZE)
		_turn([Vector2(0, -13), Vector2(17, -13), Vector2(21, -9), Vector2(22, -5), Vector2(22, 5), Vector2(21, 9), Vector2(17, 13), Vector2(0, 13)], BRONZE, 3, 24, cap)
		_turn([Vector2(21, -4), Vector2(24, -2), Vector2(24, 2), Vector2(21, 4)], BRASS, 3, 8, cap)
		_turn([Vector2(17, -4), Vector2(19, -3), Vector2(19, 3), Vector2(17, 4)], SOOT, 1, 24, frame.translated_local(Vector3.BACK*side*49))
	for i in 5:
		var p := frame.origin + Vector3.UP.rotated(Vector3.BACK, TAU*i/5)*19
		_tube(p + Vector3.FORWARD*55, p + Vector3.BACK*55, 1.8, STEEL, 2, 8)
	for z in [-145, -95]:
		_turn([Vector2(17, -2), Vector2(20, 0), Vector2(17, 2)], BRONZE, 3, 20, Transform3D(Basis.IDENTITY, Vector3(-79, 3, z)))
	_tube(Vector3(-79, 3, -50), Vector3(-79, 3, 26), 8, COPPER)
	_tube(Vector3(-79, 3, 20), Vector3(-50, 3, 44), 8, COPPER)
	_tube(Vector3(-79, 3, 9), Vector3(-79, 3, 28), 11, BRASS, 3, 8)

func _manometer() -> void:
	_tube(Vector3(53, 26, -66), DIAL*Vector3(0, -7, -23), 16, BRONZE, 3, 8)
	_tube(Vector3(88, 52, -56), Vector3(88, 13, -107), 8, COPPER)
	_tube(Vector3(88, 13, -107), Vector3(51, 13, -109), 8, COPPER)
	_turn([Vector2(0, -31), Vector2(32, -31), Vector2(45, -19), Vector2(47, -14), Vector2(47, -6), Vector2(41, 0), Vector2(0, 0)], IRON, 2, 40, DIAL)
	_turn([Vector2(43, -8), Vector2(49, -6), Vector2(49, 1), Vector2(45, 5), Vector2(41, 5), Vector2(39, 2), Vector2(39, -4)], BRASS, 3, 48, DIAL)
	_turn([Vector2(47, 2), Vector2(46, 5), Vector2(45, 5.5)], BRONZE, 3, 48, DIAL)
	_turn([Vector2(39, 0), Vector2(40, 4), Vector2(38, 4), Vector2(37, 1)], SOOT, 1, 48, DIAL)
	_turn([Vector2(38, 0.4), Vector2(0, 0.4)], Color("e6d6b3"), DIAL_FACE, 48, DIAL)
	for i in 41:
		var mark := DIAL.rotated_local(Vector3.BACK, 2.08 - 4.16*i/40)
		var major := i%5 == 0
		var ink := RED if i >= 31 else SOOT
		_plate(mark.translated_local(Vector3(0, 31 if major else 33, 0.85)), Vector3(1.7 if major else 0.8, 8 if major else 4, 0.5), ink, DIAL_FACE)
		if i%10 == 0:
			_dial_number(mark.origin + mark.basis.y*21, roundi(i*0.1), ink)
	for i in 6:
		var stud := DIAL.rotated_local(Vector3.BACK, TAU*i/6).translated_local(Vector3(0, 43, 5))
		_screw(stud.rotated_local(Vector3.BACK, i*0.73), 2)
	_plate(DIAL.translated_local(Vector3(0, -17, 1)), Vector3(1.6, 11, 0.5), SOOT, DIAL_FACE)
	_plate(DIAL.translated_local(Vector3(0, -15, 1)), Vector3(7, 1.5, 0.6), SOOT, DIAL_FACE)

func _dial_number(at: Vector3, index: int, ink: Color) -> void:
	const STROKES := [
		[Vector2(0, 3), Vector2(2, 2), Vector2(2, -2), Vector2(0, -3), Vector2(-2, -2), Vector2(-2, 2), Vector2(0, 3)],
		[Vector2(-2, 2), Vector2(0, 3), Vector2(2, 2), Vector2(2, 1), Vector2(-2, -3), Vector2(2, -3)],
		[Vector2(1, -3), Vector2(1, 3), Vector2(-2, -1), Vector2(2, -1)],
		[Vector2(1, 3), Vector2(-2, 1), Vector2(-2, -2), Vector2(0, -3), Vector2(2, -2), Vector2(2, 0), Vector2(-2, 0)],
		[Vector2(0, 0), Vector2(2, 1), Vector2(2, 2), Vector2(0, 3), Vector2(-2, 2), Vector2(-2, 1), Vector2(2, -1), Vector2(2, -2), Vector2(0, -3), Vector2(-2, -2), Vector2(-2, -1), Vector2(0, 0)]
	]
	var frame := Transform3D(DIAL.basis, at)
	var path: Array = STROKES[index]
	for i in range(1, path.size()):
		var a: Vector2 = path[i-1]
		var b: Vector2 = path[i]
		var p := (a+b)*0.5
		var stroke := frame.translated_local(Vector3(p.x, p.y, 0.9)).rotated_local(Vector3.BACK, (b-a).angle())
		_plate(stroke, Vector3(a.distance_to(b)+0.55, 1.15, 0.5), ink, DIAL_FACE)

func needle() -> ArrayMesh:
	_box(Vector3(0, 11, 2.4), Vector3(1.6, 43, 1), RED, INK)
	_box(Vector3(0, -6, 2.4), Vector3(4, 12, 1.5), SOOT, INK)
	_tube(Vector3.ZERO, Vector3.BACK*4, 4.6, BRONZE)
	_screw(Transform3D(Basis.IDENTITY, Vector3.BACK*4), 2.6)
	generate_normals()
	return commit()

func bolt() -> ArrayMesh:
	var rail := Transform3D(Basis.IDENTITY, Vector3(0, 56, -154))
	_turn([Vector2(0, -43), Vector2(13, -43), Vector2(17, -39), Vector2(17, 29), Vector2(14, 33), Vector2(0, 33)], STEEL, 2, 16, rail)
	for z in [-183, -176, -169, -129]:
		_turn([Vector2(16, z-2), Vector2(18, z), Vector2(16, z+2)], BRONZE, 3, 16, Transform3D(Basis.IDENTITY, Vector3.UP*56))
	_tube(Vector3(0, 60, -145), Vector3(-50, 78, -145), 7, STEEL, 2)
	_tube(Vector3(-41, 75, -145), Vector3(-63, 83, -145), 13, BRASS, 3, 10)
	_tube(Vector3(-46, 77, -145), Vector3(-58, 81, -145), 14, IRON, 4, 20)
	_screw(Transform3D(Basis(Vector3.UP, -PI/2), Vector3(-63, 83, -145)), 6)
	generate_normals()
	return commit()

func _pad(a: Vector3, b: Vector3, r: float, tint: Color) -> void:
	var frame := Transform3D(Basis(Quaternion(Vector3.BACK, a.direction_to(b))), a)
	var h := a.distance_to(b)
	_turn([Vector2(0, -0.65*r), Vector2(0.76*r, -0.44*r), Vector2(r, 0), Vector2(0.93*r, 0.53*h), Vector2(0.97*r, h), Vector2(0.74*r, h+0.46*r), Vector2(0, h+0.66*r)], tint, 6, 12, frame)

func _sleeve(wrist: Vector3, elbow: Vector3) -> void:
	var frame := Transform3D(Basis(Quaternion(Vector3.BACK, wrist.direction_to(elbow))), wrist)
	_turn([Vector2(31, -31), Vector2(40, -8), Vector2(43, 19), Vector2(53, 24), Vector2(54, 57), Vector2(61, 72), Vector2(52, 81), Vector2(67, 97), Vector2(60, 109), Vector2(66, 115), Vector2(72, 157), Vector2(64, 172), Vector2(80, 196), Vector2(88, wrist.distance_to(elbow))], Color("313234"), 7, 24, frame)
	_turn([Vector2(44, 4), Vector2(56, 10), Vector2(59, 49), Vector2(57, 60), Vector2(53, 62)], LEATHER, 6, 24, frame)
	for z in [12, 55]:
		_turn([Vector2(55, z-4), Vector2(60, z-3), Vector2(60, z+1), Vector2(56, z+3)], HIDE, 6, 24, frame)
	_turn([Vector2(56, 20), Vector2(61, 22), Vector2(62, 42), Vector2(57, 44)], SOOT, 6, 24, frame)
	var clasp := frame.rotated_local(Vector3.BACK, -0.72).translated_local(Vector3(0, 62, 32))
	for side in [-1, 1]:
		_plate(clasp.translated_local(Vector3(side*14, 0, 0)), Vector3(4, 6, 30), BRONZE, 3)
		_plate(clasp.translated_local(Vector3(0, 0, side*13)), Vector3(31, 6, 4), BRASS, 3)
	_plate(clasp.translated_local(Vector3(6, 3, 0)), Vector3(20, 4, 3), STEEL, 2)
	for i in [-2, -1, 1, 2]:
		var band := frame.rotated_local(Vector3.BACK, -0.72 + 0.38*i).translated_local(Vector3(0, 61, 32))
		_screw(band.rotated_local(Vector3.RIGHT, -PI/2), 3)

func _gauntlets() -> void:
	var left := Vector3(-103, -105, -310)
	_sleeve(left, Vector3(-525, -240, 2))
	_pad(left, Vector3(-55, -64, -353), 43, LEATHER)
	_pad(Vector3(-67, -46, -313), Vector3(-65, -17, -367), 23, LEATHER)
	_pad(Vector3(-65, -18, -362), Vector3(-55, 12, -405), 19, HIDE)
	_tube(Vector3(-65, -16, -367), Vector3(-64, -13, -371), 20, SOOT, 6)
	_pad(Vector3(-72, -55, -309), Vector3(-76, -31, -353), 11, HIDE)
	_tube(Vector3(-82, -11, -364), Vector3(-70, 13, -400), 1.6, LEATHER, 6, 6)
	_tube(Vector3(-87, -50, -317), Vector3(-85, -14, -365), 1.8, SOOT, 6, 6)
	_tube(Vector3(-86, -50, -319), Vector3(-84, -16, -367), 1.2, HIDE, 6, 6)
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
