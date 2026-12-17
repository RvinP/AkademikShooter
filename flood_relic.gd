extends SurfaceTool

const BRASS := Color("d59b51")
const EDGE := Color("ffe2a2")
const BRONZE := Color("895132")
const ENAMEL := Color("13383c")
const MINT := Color("67f4c8")
const ICE := Color("73dbff")
const GLOW := 11
var _count := 0

func _init() -> void:
	begin(Mesh.PRIMITIVE_TRIANGLES)

func _turn(profile: Array[Vector2], tint: Color, finish := 3, sides := 32, frame := Transform3D.IDENTITY) -> void:
	set_color(tint.srgb_to_linear())
	set_uv2(Vector2(finish,0.65))
	var length := 0.0
	for i in profile.size():
		if i:
			length += profile[i].distance_to(profile[i-1])
		for j in sides+1:
			var u := float(j)/sides
			var radial := Vector2.from_angle(u*TAU)*profile[i].x
			set_uv(Vector2(u,length*0.006))
			add_vertex(frame*Vector3(radial.x,radial.y,profile[i].y))
			if i and j:
				var back := _count-sides-1
				if profile[i-1].x > 0:
					add_index(back-1)
					add_index(_count-1)
					add_index(back)
				if profile[i].x > 0:
					add_index(back)
					add_index(_count-1)
					add_index(_count)
			_count += 1

func _rim(r: float, z: float, width: float, tint: Color, finish := 3) -> void:
	_turn([Vector2(r,z-width),Vector2(r+width,z),Vector2(r,z+width),Vector2(r-width,z),Vector2(r,z-width)],tint,finish)

func _ray(angle: float, r: float, z: float, width: float, reach: float, tint: Color, finish := 3) -> void:
	var turn := Basis(Vector3.BACK,angle)
	var frame := Transform3D(turn,turn.y*r+Vector3.BACK*z).scaled_local(Vector3(width,reach,1))
	_turn([Vector2(0,-4),Vector2(1,0),Vector2(0,5)],tint,finish,4,frame)

func _mesh() -> ArrayMesh:
	generate_normals()
	generate_tangents()
	return commit()

func compass() -> ArrayMesh:
	_rim(42,0,6,BRONZE)
	_rim(42,5,2,EDGE)
	_rim(35,0,1.4,BRASS)
	for i in 16:
		var angle := TAU*i/16
		if i%4 == 0:
			_ray(angle,21,3,7,43 if i == 0 else 28,BRASS)
			_ray(angle,24,7,2,18,EDGE,GLOW)
		elif i%2 == 0:
			_ray(angle,24,0,4,16,BRONZE)
		else:
			_ray(angle,39,2,2,6,EDGE)
	_rim(9,8,3,BRASS)
	_ray(0,0,9,7,10,Color("ff9a2c"),GLOW)
	return _mesh()

func trumpet() -> ArrayMesh:
	_turn([Vector2(8,6),Vector2(19,-77),Vector2(23,-81),Vector2(24,-77),Vector2(16,-65),Vector2(10,-46),Vector2(8,-21),Vector2(12,-5),Vector2(13,8)],BRASS,3,20)
	_rim(23,-79,2,EDGE)
	_rim(20,-70,1.6,Color("ff8235"),GLOW)
	_rim(12,-51,2,BRONZE)
	_rim(10,-30,2,EDGE)
	_rim(13,-6,3,BRONZE)
	return _mesh()

func seal() -> ArrayMesh:
	_turn([Vector2(0,-24),Vector2(44,-24),Vector2(65,-8),Vector2(65,0),Vector2(60,4),Vector2(0,4)],ENAMEL,4,48)
	_rim(63,0,4,BRONZE)
	_rim(59,5,2,BRASS)
	_rim(46,5,1.5,ICE,GLOW)
	_rim(39,5,3,BRASS)
	for i in 24:
		_ray(TAU*i/24,53,6,2,4,ICE if i%3 == 0 else EDGE,GLOW if i%3 == 0 else 3)
	for i in 6:
		_ray(TAU*i/6,22,6,7,17,BRONZE)
		_ray(TAU*i/6,21,9,2,12,ICE,GLOW)
	_rim(12,10,3,EDGE)
	_ray(PI/2,0,12,6,18,ICE,GLOW)
	return _mesh()

func crown() -> ArrayMesh:
	for i in 24:
		var angle := TAU*i/24
		var long := i%2 == 0
		_ray(angle,64,-4,8 if long else 5,37 if long else 22,BRASS if long else BRONZE)
		if long:
			_ray(angle,73,0,2,18,EDGE)
	_turn([Vector2(32,-10),Vector2(57,-10),Vector2(60,3),Vector2(30,3),Vector2(32,-10)],ENAMEL,4,48)
	_rim(59,3,4,BRASS)
	_rim(54,4,1.5,EDGE)
	_rim(32,3,4,BRONZE)
	_rim(29,6,1.5,MINT,GLOW)
	for i in 7:
		_ray(i*TAU/7,44,5,9,13,BRASS)
	return _mesh()

func jewel() -> ArrayMesh:
	_ray(0,44,8,6,10,MINT,GLOW)
	return _mesh()

func dawn() -> ArrayMesh:
	for i in 8:
		_ray(i*TAU/8,12,9,4,18 if i%2 == 0 else 9,MINT,GLOW)
	_ray(0,0,12,6,31,Color.WHITE,GLOW)
	_ray(PI/2,0,12,4,24,Color.WHITE,GLOW)
	return _mesh()
