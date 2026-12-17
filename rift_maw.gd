extends Node3D

class Carving extends "res://worm_tissue.gd":
	const BASALT := Color("211c27")
	const SLATE := Color("524653")
	const RUST := Color("a05436")
	const ASH := Color("b89975")
	const BONE := Color("ffdf9a")
	const COAL := Color("1c070d")
	const BLOOD := Color("84181c")
	const MAGMA := Color("ff3609")
	const SUN := Color("fff2a1")
	var rng := RandomNumberGenerator.new()

	func _init() -> void:
		super()
		rng.seed = 73881
		var noise: Texture2D = material.get_shader_parameter("grain")
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 pulse;
uniform float age;
uniform bool throat;
varying vec3 local;
void vertex() {
	local = VERTEX;
	if (throat) {
		float deep = 1.0 - smoothstep(0.1, 0.88, VERTEX.z);
		VERTEX.xy *= 1.0 + deep * 0.13 * sin(11.0 * VERTEX.z - 5.3 * age);
	}
}
void fragment() {
	vec2 uv = local.xy + local.z * vec2(-0.49, 0.78);
	float warp = texture(grain, uv * 0.17).r;
	vec2 fault = vec2(uv.x * 0.39, uv.y * 0.29) + warp * 0.19;
	float flow = texture(grain, fault).r;
	float grit = texture(grain, uv * 2.1 + warp * 0.18).r;
	float band = texture(grain, uv * vec2(0.18, 1.5) + flow * 0.35).r;
	float split = abs(flow - 0.48 + 0.06 * (grit - 0.5));
	float molten = smoothstep(0.32, 0.6, warp) * (1.0 - smoothstep(0.004, 0.026, split));
	float stone = 1.0 - smoothstep(0.035, 0.148, COLOR.r - COLOR.g);
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5);
	float relief = grit * 0.036 + band * 0.019 + 0.025 * smoothstep(0.0, 0.07, split);
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	NORMAL = normalize(NORMAL - (a * dFdx(relief) + b * dFdy(relief)) * sign(det) / max(abs(det), 0.0000001));
	vec3 surface = COLOR.rgb * (0.25 + 0.67 * grit + 0.46 * band + 0.34 * warp);
	ALBEDO = surface;
	ROUGHNESS = 0.37 + 0.41 * stone + 0.19 * grit;
	vec3 lava = mix(vec3(1.0, 0.096, 0.009), vec3(1.0, 0.33, 0.04), pulse.y);
	float surge = 0.23 + 0.43 * pulse.y + 1.17 * pulse.x;
	float flicker = 0.73 + 0.27 * sin(age * 5.3 + local.y * 2.3 + warp * 11.0);
	vec3 light = surface * (0.24 + 0.18 * grit) + rim * vec3(0.18, 0.12, 0.15);
	light += stone * molten * (surge + 0.17) * lava * flicker;
	light += COLOR.a * (0.82 + surge + flicker) * (0.77 * COLOR.rgb + 0.38 * lava);
	if (throat) {
		float depth = 1.0 - smoothstep(0.0, 0.82, local.z);
		light += lava * (0.1 + surge * 0.6) * depth * depth * (warp + 0.45 * flicker);
	}
	EMISSION = light + pulse.z * vec3(0.92, 0.29, 0.13) * (0.57 + grit);
}
"""
		material.shader = shader
		material.set_shader_parameter("grain",noise)

	func _crag(root: Vector3, end: Vector3, width: float, hue := SLATE, depth := 0.76) -> void:
		const SIDES := 7
		var axis := end-root
		var frame := Basis(Quaternion(Vector3.UP,axis.normalized()))
		var turn := rng.randf_range(0,TAU)
		var skew := rng.randf_range(-0.27,0.27)
		_surface.set_smooth_group(-1)
		for j in 5:
			var t := 0.25*j
			var radius := width*(1.02-0.44*t-0.55*t*t*t)
			for i in SIDES:
				var angle := turn+i*TAU/SIDES+0.12*t
				var edge := Vector3(sin(angle),0,cos(angle)*depth)
				var step := t+rng.randf_range(-0.093,0.093)*(1.0-t)
				var p := root+axis*step+frame*(edge*radius*rng.randf_range(0.69,1.22)+Vector3.RIGHT*width*skew*sin(PI*t))
				var color := BASALT.lerp(hue,t*rng.randf_range(0.58,1.14))
				color.a = 0.0
				_surface.set_color(color)
				_surface.add_vertex(p)
				if j:
					var a := _index+i
					var b := _index+(i+1)%SIDES
					_surface.add_index(a-SIDES)
					_surface.add_index(a)
					_surface.add_index(b-SIDES)
					_surface.add_index(b-SIDES)
					_surface.add_index(a)
					_surface.add_index(b)
			_index += SIDES
		_surface.set_smooth_group(0)

	func _vein(a: Vector3, b: Vector3, width: float) -> void:
		var d := b-a
		var crack: Array[Vector4] = []
		for i in 9:
			var t := i/8.0
			var p := a+t*d+Vector3(sin(i*3.84)*width,cos(i*2.4)*width,0)*sin(PI*t)
			crack.append(Vector4(p.x,p.y,p.z,width*(1.01-t)))
		grow(crack,MAGMA,SUN,0.83,6,1.0)

	func mountain() -> ArrayMesh:
		grow([Vector4(0,-4.3,-0.65,3.54),Vector4(0,-2.36,-0.36,3.37),Vector4(0,-0.47,-0.57,2.93),Vector4(0,0.99,-0.55,3.52),Vector4(0,2.89,-0.68,3.27),Vector4(0,4.42,-0.33,1.71),Vector4(0,4.85,-0.52,0.01)],BASALT,SLATE,0.64,28)
		for i in 33:
			var angle := TAU*i/33.0
			var ray := Vector3(sin(angle),0,cos(angle))
			var end := ray*rng.randf_range(3.21,4.81)
			end.y = rng.randf_range(-2.87,-1.34)
			_crag(ray*2.61+Vector3.DOWN*4.15,end,rng.randf_range(0.47,1.34),RUST if i%5 == 0 else SLATE)
		for s: int in [-1,1]:
			for i in 14:
				var t := i/13.0
				var shoulder := Vector3(s*(2.14+0.41*sin(3.8*i)),2.48-4.97*t,0.22+cos(i*2.86))
				var end := shoulder+Vector3(s*rng.randf_range(1.54,3.36),3.64-5.77*t,rng.randf_range(-0.73,0.04))
				_crag(shoulder,end,rng.randf_range(0.69,1.32),SLATE.lightened(0.14*t))
				_vein(shoulder+Vector3.BACK*0.66,end,0.115)
			for i in 9:
				var x := s*(0.16+0.29*i)
				var start := Vector3(x,1.03+0.13*i,-0.63+0.44*sin(5*i))
				var end := Vector3(x*1.63,6.97-0.22*i+0.67*cos(3.18*i),start.z-0.46)
				_crag(start,end,0.91-i*0.036,ASH if i%4 == 0 else SLATE)
				_crag(start,end+Vector3(0,-0.23,0.81),0.38,RUST)
		return finish()

	func brow() -> ArrayMesh:
		for s: int in [-1,1]:
			for i in 10:
				var t := i/9.0
				var root := Vector3(s*(0.64+1.32*t),1.69-2.95*t,-1.2)
				var tip := Vector3(s*(2.38+1.12*sin(PI*t)),3.52-6.64*t+0.16*sin(i*8.46),0.02+0.63*cos(i*2.96))
				_crag(root,tip,rng.randf_range(0.69,1.03),SLATE.lightened(0.16))
			_crag(Vector3(s*0.56,1.44,-0.15),Vector3(s*0.38,4.14,-0.23),0.96,ASH)
			_crag(Vector3(s*1.21,1.6,-0.46),Vector3(s*2.12,3.73,-0.37),1.07,SLATE)
			grow([Vector4(s*0.15,1.38,0.47,0.037),Vector4(s*0.88,1.61,0.54,0.49),Vector4(s*1.64,1.89,0.37,0.47),Vector4(s*2.48,2.31,-0.07,0.017)],COAL,BASALT,1.33,12)
			grow([Vector4(s*0.29,1.37,0.95,0.011),Vector4(s*0.88,1.55,1.05,0.193),Vector4(s*1.42,1.76,0.98,0.229),Vector4(s*2.29,2.17,0.46,0.002)],SUN,MAGMA,0.72,10,1.0)
			grow([Vector4(s*1.09,1.34,1.168,0.004),Vector4(s*1.14,1.69,1.203,0.092),Vector4(s*1.17,1.95,1.11,0.005)],COAL,BASALT,0.67,7)
			_crag(Vector3(s*0.37,1.86,0.42),Vector3(s*3.18,2.62,0.35),0.668,ASH,1.18)
			_crag(Vector3(s*1.29,1.22,0.06),Vector3(s*2.94,1.89,0.74),0.46,RUST)
			_vein(Vector3(s*0.18,1.41,1.02),Vector3(s*0.64,3.46,0.44),0.12)
			_vein(Vector3(s*1.59,1.44,0.81),Vector3(s*2.61,1.13,0.63),0.081)
		return finish()

	func _rim(angle: float) -> Vector3:
		var x := sin(angle)
		var y := cos(angle)
		var warp := 0.064*sin(7*angle)+0.06*cos(11*angle)
		return Vector3(x*(2.19+0.19*y+warp),y*(1.48-0.21*y+warp)-0.25,1.01-0.42*x*x+warp)

	func gorge() -> ArrayMesh:
		const SIDES := 96
		for j in 23:
			var t := j/22.0
			for i in SIDES:
				var angle := TAU*i/SIDES
				var rim := _rim(angle)
				var p := rim*(t+0.046*sin(18.9*t)*t)
				p.z = lerpf(-0.43,rim.z,t*t)+0.053*cos(j*2.2+0.42*sin(angle*11.0))
				var color := COAL.lerp(BLOOD,t*t*(0.7+0.15*cos(j*2.2)))
				color.a = 0.078*t
				_surface.set_color(color)
				_surface.add_vertex(p)
				if j:
					var a := _index+i
					var b := _index+(i+1)%SIDES
					_surface.add_index(a-SIDES)
					_surface.add_index(b-SIDES)
					_surface.add_index(a)
					_surface.add_index(a)
					_surface.add_index(b-SIDES)
					_surface.add_index(b)
			_index += SIDES
		for i in 23:
			var angle := TAU*i/23.0
			var p := _rim(angle)
			var mid := _rim(angle-0.17)*0.63
			grow([Vector4(p.x,p.y,p.z,0.109),Vector4(mid.x,mid.y,0.11,0.174),Vector4(p.x*0.28,p.y*0.29,-0.22,0.089),Vector4(0,0,-0.32,0.005)],BLOOD,COAL,0.62,7)
		grow([Vector4(0,0,-0.42,0.31),Vector4(0,0,-0.23,0.59),Vector4(0,0,0.038,0.41),Vector4(0,0,0.105,0.006)],BLOOD,MAGMA,1.16,20,1.0)
		grow([Vector4(0,-0.621,-0.026,0.006),Vector4(0,-0.26,0.086,0.117),Vector4(0,0,0.136,0.15),Vector4(0,0.31,0.088,0.103),Vector4(0,0.61,-0.018,0.004)],SUN,SUN,0.63,10,1.0)
		return finish()

	func teeth(upper: bool) -> ArrayMesh:
		var offset := 0.0 if upper else PI
		var lip: Array[Vector4] = []
		for i in 33:
			var p := _rim(offset+PI*(i/32.0-0.5))
			lip.append(Vector4(p.x,p.y,p.z-0.175,0.28+0.03*cos(7*i)))
		grow(lip,BLOOD,RUST,1.09,12)
		for i in 21:
			var angle := offset+PI*((i+0.5)/21.0-0.5)
			var root := _rim(angle)
			var direction := Vector3(-0.62*sin(angle),-cos(angle),0).normalized()
			var length := rng.randf_range(0.34,0.77)
			if i == 4 or i == 16:
				length = 1.29 if upper else 1.01
			var size := 0.11+0.1*length
			var mid := root+direction*length*0.47+Vector3.BACK*0.094
			var tip := root+direction*length-Vector3.BACK*0.23
			grow([Vector4(root.x,root.y,root.z-0.18,size*0.72),Vector4(root.x,root.y,root.z,size),Vector4(mid.x,mid.y,mid.z,size*0.79),Vector4(tip.x,tip.y,tip.z,0.003)],RUST,BONE,0.89,7,0.16)
			var barb := root*0.79+direction*(0.49*length)
			grow([Vector4(root.x*0.85,root.y*0.85,root.z-0.42,0.11),Vector4(barb.x,barb.y,root.z-0.38,0.013)],BLOOD,ASH,0.74,6)
			var outer := root-0.23*direction-Vector3.BACK*0.53
			var end := outer-direction*rng.randf_range(0.47,1.22)
			if upper:
				end.y = minf(end.y,1.41+absf(end.x)*0.17)
			_crag(outer-Vector3.BACK*0.18,end,0.43,SLATE.lightened(0.15),1.31)
		return finish()

	func root_arm() -> ArrayMesh:
		grow([Vector4(0,0,-0.19,0.19),Vector4(0,0,0,0.69),Vector4(0,0.054,0.39,0.61),Vector4(0,0.032,0.71,0.46),Vector4(0,0,1.08,0.41)],BASALT,RUST,0.89,14)
		for i in 8:
			var turn := Basis(Vector3.BACK,TAU*i/8.0)
			grow([Vector4(0.27,0.63,-0.061,0.22),Vector4(0.48,0.42,0.24,0.19),Vector4(0.49,0.09,0.51,0.162),Vector4(0.46,-0.14,0.74,0.134),Vector4(0.16,-0.34,1.16,0.07)],SLATE,RUST,0.86,8,0.0,turn)
			grow([Vector4(0.08,0.62,0.004,0.063),Vector4(0.31,0.51,0.32,0.097),Vector4(0.42,0.23,0.61,0.043),Vector4(0.41,-0.14,1,0.03)],BLOOD,MAGMA,0.8,6,0.8,turn)
			var point := turn*Vector3(0.14,0.51,0.35)
			_crag(point,turn*Vector3(0.13,1.19+0.29*sin(4*i),0.04),0.31,ASH,0.42)
		return finish()

	func claw() -> ArrayMesh:
		grow([Vector4(0,0,-0.18,0.12),Vector4(0,0,0,0.68),Vector4(0,0.15,0.34,0.79),Vector4(0,0,0.65,0.28)],BASALT,SLATE,0.87,14)
		for i in 5:
			var x := (i-2)*0.33
			var tip := 1.39-0.46*x*x
			grow([Vector4(x*0.54,0.18,0,0.28),Vector4(x,0.28,0.41,0.31),Vector4(x*1.49,0.24,0.78,0.218),Vector4(x*1.82,-0.12,tip,0.146),Vector4(x*1.91,-0.68,tip-0.19,0.006)],BASALT,ASH,0.91,8)
			_crag(Vector3(x,0.18,0.38),Vector3(x*1.53,0.95,0.27),0.28,SLATE)
			_vein(Vector3(x,0.41,0.41),Vector3(x*1.79,0.05,tip),0.093)
		return finish()

var _body: MeshInstance3D
var _head: MeshInstance3D
var _throat: MeshInstance3D
var _upper: MeshInstance3D
var _lower: MeshInstance3D
var _arms: Array[MeshInstance3D] = []
var _stone: ShaderMaterial
var _fire: ShaderMaterial

func _init() -> void:
	var shape := Carving.new()
	_stone = shape.material
	_fire = _stone.duplicate()
	_fire.set_shader_parameter("throat",true)
	_body = _part(self,shape.mountain())
	_head = _part(self,shape.brow())
	_throat = _part(_head,shape.gorge())
	_throat.material_override = _fire
	_upper = _part(_head,shape.teeth(true))
	_lower = _part(_head,shape.teeth(false))
	var branch := shape.root_arm()
	var claw := shape.claw()
	for i in 6:
		_arms.append(_part(self,branch))
		_arms.append(_part(self,branch))
		_arms.append(_part(self,claw))
	pose(0.0,0.0,0.0,Vector3.ZERO,false,0.0)

func _part(host: Node3D, mesh: ArrayMesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	host.add_child(part)
	return part

func _span(part: Node3D, a: Vector3, b: Vector3, girth: float) -> void:
	var axis := b-a
	var right := Vector3.UP.cross(axis).normalized()
	var up := axis.cross(right).normalized()
	part.transform = Transform3D(Basis(right*girth,up*girth,axis),a)

func _reach(i: int, age: float, windup: float, strike: float, target: Vector3, fury: float, ground) -> void:
	var s := -1 if i%2 == 0 else 1
	var row := i>>1
	var t := age*2.32+i*2.16
	var lift := windup*(1.0-strike)
	var brace := maxf(strike,windup)
	var girth := 1.49-0.27*row
	var shoulder := _body.transform*Vector3(2.42*s,1.76-0.73*row,0.09-1.11*row)
	var elbow := Vector3(s*(5.03+0.51*row),4.97-0.66*row,1.07-1.78*row)
	elbow.y += 0.41*cos(t)+2.35*lift-1.34*strike
	elbow.x += s*(0.33*sin(t)+0.95*lift)
	var foot := Vector3(s*(4.48+1.35*row),0.0,4.17-3.49*row)
	foot.z += 0.43*cos(t)*(1.0-brace)
	if row == 0:
		foot.x += strike*clampf(target.x,-1.29,1.29)
		foot.z += strike*clampf(target.z-4.17,0.0,2.79)
	if ground:
		var point := to_global(foot)
		point.y = ground.height_at(point)
		foot.y = to_local(point).y
	var reach := (0.46+0.29*fury)*maxf(0.0,sin(t))*(1.0-brace)+(3.82-0.82*row)*lift
	var hand := _arms[3*i+2]
	hand.position = foot+Vector3(0,0.79*girth+reach,0)
	hand.rotation = Vector3(0.15+0.077*cos(t)-0.63*lift,s*(0.52*row-0.46),s*0.09*sin(t))
	hand.scale = Vector3.ONE*girth
	_span(_arms[3*i],shoulder,elbow,girth*1.14)
	_span(_arms[3*i+1],elbow,hand.position,girth)

func pose(age: float, windup: float, strike: float, target: Vector3, frenzy: bool, hit: float, ground = null) -> void:
	var fury := 1.0 if frenzy else 0.0
	var breath := sin(age*2.37+0.26*sin(age*4.01))
	var lift := windup*(1.0-strike)
	var pulse := Vector3(maxf(windup,strike),fury,hit)
	_stone.set_shader_parameter("pulse",pulse)
	_stone.set_shader_parameter("age",age)
	_fire.set_shader_parameter("pulse",pulse)
	_fire.set_shader_parameter("age",age)
	_body.position = Vector3(0,3.05+0.13*breath+0.47*lift-0.28*strike,-0.18*hit)
	_body.rotation = Vector3(0.03*breath-0.12*lift+0.11*strike,0.043*sin(age*1.52),0.034*cos(age*2.2))
	_head.position = Vector3(0,4.35,2.4)
	_head.rotation = Vector3(0.31+0.046*breath-0.13*lift+0.12*strike,0.054*sin(age*1.85)+clampf(atan2(target.x,maxf(0.1,target.z)),-0.29,0.29),0.06*cos(age*1.57)+0.12*hit)
	var gape := 0.069*breath+0.09*fury+0.24*lift-0.11*strike+0.07*hit
	_throat.scale.y = 1.0+gape
	_upper.position.y = 0.91*gape
	_lower.position.y = -1.32*gape
	_lower.rotation.x = gape*0.48
	for i in 6:
		_reach(i,age,windup,strike,target,fury,ground)
