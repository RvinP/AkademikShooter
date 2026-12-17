extends RefCounted

const DURATION := 0.94
const SEAL := Vector2(376,496)
const VEIN := Color("480419")
const BLOOD := Color("ff153a")
const EMBER := Color("ffb790")
const STEPS := 48
var _strand := PackedVector2Array()
var _thread := PackedVector2Array()
var _tip := PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])

func _init() -> void:
	_strand.resize(STEPS+1)
	_thread.resize(STEPS+1)

func draw(canvas: CanvasItem, camera: Camera3D, sources: PackedVector3Array, age: float) -> void:
	var phase := age/DURATION
	var strength := 1.0-smoothstep(0.65,1.0,phase)
	for i in sources.size():
		if camera.is_position_in_frustum(sources[i]):
			_tendril(canvas,camera.unproject_position(sources[i]),phase,strength,i)
	var radius := (48+6*sin(phase*TAU*3))*smoothstep(0.0,0.12,phase)*strength
	if radius < 1:
		return
	canvas.draw_circle(SEAL,radius*1.3,Color(VEIN,0.6*strength))
	canvas.draw_circle(SEAL,radius,Color(VEIN,0.9*strength))
	canvas.draw_arc(SEAL,radius,0,TAU,64,BLOOD,3,true)
	canvas.draw_arc(SEAL,radius*0.85,0,TAU,64,EMBER,1,true)
	for i in 6:
		var angle := TAU*i/6+phase*2.4
		var axis := Vector2.from_angle(angle)
		var edge := SEAL+axis*radius
		canvas.draw_line(edge,SEAL+axis.rotated(TAU/3)*radius,BLOOD,2,true)
		canvas.draw_line(edge,SEAL+axis*radius*1.43,EMBER,2,true)
		canvas.draw_arc(SEAL,radius*1.2,-angle,-angle+0.76,16,BLOOD,3,true)
	drop(canvas,SEAL,radius*0.32,BLOOD)

func _tendril(canvas: CanvasItem, source: Vector2, phase: float, strength: float, index: int) -> void:
	var normal := source.direction_to(SEAL).orthogonal()
	var spread := minf(130,source.distance_to(SEAL)*0.46)
	var fan := sin(1.0+index*2.4)
	var tail := smoothstep(0.35,0.93,phase)
	var head := smoothstep(0,0.24,phase)
	if tail >= head:
		return
	for i in STEPS+1:
		var t := lerpf(tail,head,float(i)/STEPS)
		var twist := 12*t-18*phase+index*2.4
		var wave := normal*spread*sin(t*PI)
		_strand[i] = source.lerp(SEAL,t)+wave*(fan+0.18*sin(twist))
		_thread[i] = _strand[i]+wave*0.22*sin(1.6*twist)
	canvas.draw_polyline(_thread,Color(BLOOD,strength),1.6,true)
	canvas.draw_polyline(_strand,Color(VEIN,strength),11,true)
	canvas.draw_polyline(_strand,Color(BLOOD,strength),6,true)
	canvas.draw_polyline(_strand,Color(EMBER,strength),1.7,true)
	for bead in 5:
		var t := fposmod(phase*2.0+bead*0.2+index*0.07,1.0)
		var point := _strand[roundi(t*STEPS)]
		var size := strength*(3+5*sin(PI*t))
		canvas.draw_circle(point,size*2,Color(BLOOD,0.22))
		canvas.draw_circle(point,size,BLOOD)
		canvas.draw_circle(point,size*0.54,EMBER)

func drop(canvas: CanvasItem, center: Vector2, radius: float, ink: Color) -> void:
	var point := center+Vector2.DOWN*radius*0.4
	canvas.draw_circle(point,radius,ink,true,-1,true)
	_tip[0] = point+Vector2(-0.84,-0.54)*radius
	_tip[1] = point+Vector2(0,-1.85)*radius
	_tip[2] = point+Vector2(0.84,-0.54)*radius
	canvas.draw_colored_polygon(_tip,ink)
	canvas.draw_circle(point+Vector2(-0.4,0.15)*radius,0.24*radius,EMBER)
