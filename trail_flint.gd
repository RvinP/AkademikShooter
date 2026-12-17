extends SurfaceTool

const SIDES := 16
var _count := 0

func build() -> ArrayMesh:
	begin(Mesh.PRIMITIVE_TRIANGLES)
	set_smooth_group(-1)
	_band(-97,0.2,0.2,12,false)
	_band(-91,23,20,12)
	_band(-75,20,18,12)
	_band(61,17,16,12)
	_band(78,22,18,12)
	_band(86,15,12,12)
	for i in 16:
		var y := -78.0 + i*9.8
		var radius := 21.0 + 1.4*cos(i*0.4)
		_band(y,radius,radius-2,6,false,4)
		_band(y+4,radius+1,radius-1,6,true,4)
		_band(y+9,radius,radius-2,6,true,4)
	_band(68,18,11,13,false)
	_band(95,34,14,13)
	for i in 14:
		var t := i/14.0
		_band(104+i*11,39*(1-t*t),15*(1-t*t),13)
	_band(260,0.2,0.2,13)
	for side: int in [-1,1]:
		for i in 3:
			var base := 68 + i*8
			_band(base,33,20+side,6,false,side*16)
			_band(base+7,34,20+side,6,true,side*16)
	generate_normals()
	generate_tangents()
	return commit()

func _band(y: float, width: float, depth: float, finish: int, join := true, skew := 0.0) -> void:
	for i in SIDES+1:
		var angle := TAU*(i%SIDES)/SIDES
		var flake := sin(7.43*y + 2.71*(i%SIDES))
		var pos := Vector3(width*cos(angle),y+skew*cos(angle),depth*sin(angle))
		var tint := Color("723b20") if finish == 12 else Color("aa7042")
		if finish == 13:
			pos.x *= 1.0 + 0.06*flake
			pos.y += 3*flake
			pos.z *= absf(sin(angle))*(1.0+0.22*flake)
			var bevel := smoothstep(0.76,1,absf(cos(angle)))
			tint = Color("354755").lerp(Color("abc5ce"),bevel)
		set_color(tint*(0.88+0.12*flake))
		set_uv(Vector2(i*0.044,pos.y*0.005))
		set_uv2(Vector2(finish,0.65))
		add_vertex(pos)
		if join and i > 0:
			var lower := _count-SIDES-2
			add_index(lower)
			add_index(lower+1)
			add_index(_count-1)
			add_index(lower+1)
			add_index(_count)
			add_index(_count-1)
		_count += 1
