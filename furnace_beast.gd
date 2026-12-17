extends Node3D

const COAL := Color("1c1820")
const SLAG := Color("483838")
const ASH := Color("766661")
const CINDER := Color("9b240d")
const LAVA := Color("ff4904")
const HOT := Color("ffe563")
const HEAD := Vector3(0,4.35,2.4)
const BASALT := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 pulse;
uniform float age;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec2 uv = p.xy + vec2(0.65,-0.47)*p.z;
	float warp = texture(grain,uv*0.24).r;
	float grit = texture(grain,uv*1.8).r;
	float field = texture(grain,uv*0.102+vec2(warp,grit)*vec2(0.076,0.013)).r;
	float fault = abs(field-0.486);
	float crust = smoothstep(0.003,0.022+0.009*pulse.x,fault);
	float vent = smoothstep(0.42,0.76,COLOR.r-COLOR.b);
	float seam = (1.0-crust)*smoothstep(0.36,0.62,warp+0.12*pulse.y);
	float flow = texture(grain,uv*0.2+vec2(warp*0.08,-age*0.37)).r;
	vec3 heat = mix(vec3(1.0,0.052,0.002),vec3(1.0,0.69,0.098),smoothstep(0.37,0.79,flow+COLOR.g*0.46));
	vec3 stone = COLOR.rgb*(0.23+grit*0.72+warp*0.31)*mix(0.54,1.0,crust);
	vec3 facet = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	NORMAL = normalize(mix(NORMAL,facet*sign(dot(facet,NORMAL)),0.85));
	float rim = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.4);
	ALBEDO = stone;
	ROUGHNESS = 0.84-vent*0.42;
	float ember = seam*(0.33+flow)+vent*(0.74+flow)+COLOR.a*1.59;
	EMISSION = heat*ember*(0.77+pulse.x*1.19+pulse.y*0.53)+stone*0.21;
	EMISSION += rim*mix(vec3(0.19,0.15,0.16),vec3(0.76,0.16,0.02),warp+pulse.x*0.27)+pulse.z*vec3(0.74,0.37,0.15);
}
"""

class Foundry extends "res://worm_tissue.gd":
	func rock(a: Vector3, b: Vector3, radius: float, depth: float, base: Color, top: Color, glow := 0.0) -> void:
		var axis := b-a
		var seed_angle := a.dot(Vector3(2.14,4.67,1.48))+radius*8.01
		var side := axis.cross(Vector3.BACK if absf(axis.normalized().z) < 0.91 else Vector3.UP).normalized()
		var front := axis.normalized().cross(side)
		const WIDTH := [0.009,0.84,1.0,0.87,0.64,0.008]
		const HEIGHT := [0.0,0.06,0.35,0.83,0.96,1.0]
		const N := 8
		for j in WIDTH.size():
			var t: float = HEIGHT[j]
			for i in N:
				var angle := TAU*i/N+seed_angle+t*0.24
				var chip := sin(i*14.23+j*4.68+seed_angle*2.39)
				var reach: float = radius*WIDTH[j]*(0.96+0.117*chip)
				var p := a+axis*(t+0.049*chip*sin(PI*t))+reach*(side*cos(angle)+front*sin(angle)*depth)
				var tint := base.lerp(top,t)*(0.88+0.15*chip)
				tint.a = glow
				_surface.set_color(tint)
				_surface.add_vertex(p)
				if j > 0:
					var u := _index+i
					var v := _index+(i+1)%N
					_surface.add_index(u-N)
					_surface.add_index(u)
					_surface.add_index(v-N)
					_surface.add_index(v-N)
					_surface.add_index(u)
					_surface.add_index(v)
			_index += N

var _skin: ShaderMaterial
var _trunk := Node3D.new()
var _head := Node3D.new()
var _jaw := Node3D.new()
var _arms: Array[MeshInstance3D] = []
var _legs: Array[MeshInstance3D] = []
var _vents: Array[Vector3] = []
var _sparks: Array[MeshInstance3D] = []

func _init() -> void:
	var c := Foundry.new()
	_skin = c.material
	var grain: Texture2D = _skin.get_shader_parameter("grain")
	_skin.shader = Shader.new()
	_skin.shader.code = BASALT
	_skin.set_shader_parameter("grain",grain)
	add_child(_trunk)
	add_child(_head)
	_head.add_child(_jaw)
	_carapace(c)
	c.attach(_trunk)
	_face(c)
	c.attach(_head)
	_bite(c)
	c.attach(_jaw)
	var upper := _column(c,0.9,0.71)
	var forearm := _column(c,0.72,1.08)
	var shin := _column(c,1.06,0.86)
	var foot := _foot(c)
	for s: int in [-1,1]:
		_arms.append(_part(upper))
		_arms.append(_part(forearm))
		_arms.append(_part(_hammer(c,s)))
		_legs.append(_part(shin))
		_legs.append(_part(foot))
	c.rock(Vector3.ZERO,Vector3(0.08,0.29,0),0.087,0.79,LAVA,HOT,0.96)
	var spark := c.finish()
	for i in _vents.size()*4:
		var fleck := _part(spark)
		fleck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sparks.append(fleck)
	pose(0,0,0,Vector3.ZERO,false,0)

func _part(mesh: ArrayMesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	add_child(part)
	return part

func _carapace(c: Foundry) -> void:
	c.rock(Vector3(0,-1.8,-0.63),Vector3(0,2.32,-0.48),2.13,0.81,COAL,CINDER)
	c.rock(Vector3(0,-1.24,0.88),Vector3(0,1.49,1.63),1.37,0.64,CINDER,LAVA,0.3)
	for s: int in [-1,1]:
		c.rock(Vector3(s*0.41,0.72,0.4),Vector3(s*2.96,1.65,-0.41),1.51,1.35,COAL,SLAG)
		for i in 4:
			var y := -1.14+i*0.61
			var x := 1.53+0.34*i
			c.rock(Vector3(s*0.12,y-0.27,1.16+i*0.19),Vector3(s*x,y+0.33,0.41),0.48+i*0.059,1.17,SLAG,COAL)
			c.rock(Vector3(s*0.06,y-0.021,1.22+i*0.19),Vector3(s*x,y+0.62,0.47),0.19,1.3,LAVA,CINDER,0.29)
		for i in 6:
			var angle := i*0.66
			var root := Vector3(s*(1.68+1.23*sin(angle)),0.96,1.09*cos(angle)-0.25)
			var top := root+Vector3(s*(0.38+sin(angle)*0.46),1.31+sin(angle)*0.86+0.37*cos(i*4.1),-0.57)
			c.rock(root,top,0.72,0.89,COAL,ASH)
		var hip := Vector3(s*1.33,-1.41,-0.61)
		c.rock(hip,Vector3(s*1.7,-0.17,-0.13),1.18,1.14,SLAG,COAL)
	for i in 7:
		var lane := i-3
		var height := 4.93-0.53*absf(lane)+0.48*sin(i*7.58)
		var top := Vector3(lane*0.986,height,-1.94+absf(lane)*0.26)
		var root := Vector3(lane*0.63,0.42,-0.83)
		var axis := (top-root).normalized()
		c.rock(root,top,0.63,1.14,CINDER,SLAG)
		c.rock(top-axis*0.41,top+axis*0.13,0.51,0.96,LAVA,HOT,0.83)
		for j in 5:
			var offset := Vector3(cos(j*TAU/5.0),0,sin(j*TAU/5.0))*0.46
			c.rock(root+offset,top+offset+axis*(0.16+sin(j*3.86+i)*0.41),0.283,1,COAL,ASH)
		_vents.append(top)

func _face(c: Foundry) -> void:
	c.rock(Vector3(0,-0.47,-0.49),Vector3(0,0.83,-0.29),1.54,0.95,COAL,SLAG)
	c.rock(Vector3(0,-0.94,0.44),Vector3(0,0.22,0.58),1.16,0.56,CINDER,LAVA,0.42)
	c.rock(Vector3(0,-0.79,0.86),Vector3(0,-0.19,0.91),0.89,0.37,LAVA,HOT,0.91)
	for s: int in [-1,1]:
		c.rock(Vector3(s*0.15,0.31,0.98),Vector3(s*1.24,0.71,0.58),0.42,0.94,COAL,COAL)
		c.rock(Vector3(s*0.26,0.31,1.314),Vector3(s*1.13,0.62,0.96),0.145,1.03,HOT,LAVA,1)
		c.rock(Vector3(s*0.19,0.65,1.24),Vector3(s*1.63,1.32,0.09),0.44,1.31,SLAG,ASH)
		c.rock(Vector3(s*1.21,-0.55,0.39),Vector3(s*1.48,0.69,0.1),0.37,1.84,CINDER,SLAG)
		c.rock(Vector3(s*0.12,0.02,1.29),Vector3(s*1.38,0.11,0.64),0.232,1.56,SLAG,COAL)
		c.rock(Vector3(s*1.24,0.07,0.41),Vector3(s*1.83,-0.56,-0.73),0.367,1.2,ASH,COAL)
		for i in 4:
			var x := s*(0.144+0.254*i)
			var z := 1.43-0.44*x*x
			var h := 0.56 if i == 3 else 0.28+0.083*cos(i*3.1+s)
			c.grow([Vector4(x,0.11,z,0.164),Vector4(x,-0.09,z+0.05,0.159),Vector4(x,-h*0.91,z,0.064),Vector4(x*0.91,-h,z-0.05,0.006)],SLAG,CINDER,0.96,6)
	c.rock(Vector3(0,0.034,1.28),Vector3(0,1.28,0.41),0.339,1.14,COAL,ASH)
	c.rock(Vector3(0,0.6,1.26),Vector3(0,1.35,0.56),0.099,1.0,LAVA,CINDER,0.42)

func _bite(c: Foundry) -> void:
	c.rock(Vector3(0,-1.29,0.52),Vector3(0,-0.94,0.76),1.11,0.82,COAL,SLAG)
	for s: int in [-1,1]:
		c.rock(Vector3(s*1.24,-0.22,-0.12),Vector3(s*0.46,-1.21,1.05),0.421,0.94,COAL,SLAG)
		c.rock(Vector3(s*0.92,-1.18,0.86),Vector3(s*1.28,-0.31,1.21),0.176,1.23,SLAG,ASH)
		for i in 4:
			var x := s*(0.115+i*0.208)
			var z := 1.46-0.36*x*x
			c.grow([Vector4(x,-1.17,z-0.1,0.149),Vector4(x,-0.93,z,0.105),Vector4(x,-0.74+0.09*sin(i*4.1),z,0.011)],SLAG,CINDER,1,6)

func _column(c: Foundry, start: float, end: float) -> ArrayMesh:
	c.rock(Vector3(0,0,-0.09),Vector3(0,0,1.06),0.81*minf(start,end),1.0,CINDER,LAVA,0.32)
	for i in 8:
		var normal := Vector3(cos(i*TAU/8),sin(i*TAU/8),0)
		var a := normal*start*0.71-Vector3.BACK*0.086
		var b := normal*end*0.76+Vector3.BACK*(1.01+sin(i*3.63)*0.058)
		c.rock(a,b,0.398,1.16,SLAG,ASH if i%3 == 0 else COAL)
	return c.finish()

func _hammer(c: Foundry, s: int) -> ArrayMesh:
	c.rock(Vector3(0,0.93,-0.48),Vector3(0,-0.53,0.46),1.14,1.03,COAL,CINDER)
	for i in 4:
		var x := s*(i-1.42)*0.539
		var z := 1.11-0.34*x*x
		var knuckle := Vector3(x,-0.51,z)
		c.rock(Vector3(x,0.76-0.27*x*x,0.316),knuckle,0.39,1.05,SLAG,ASH)
		c.rock(knuckle,Vector3(x,-0.91,0.38),0.359,1.1,CINDER,COAL)
		c.rock(Vector3(x,-0.73,0.81),Vector3(x,-0.61,-0.47),0.343,1.13,SLAG,COAL)
		c.rock(Vector3(x,0.49,0.74),Vector3(x,-0.37,z+0.11),0.088,1.77,CINDER,LAVA,0.32)
	c.rock(Vector3(-s*0.68,0.35,0.09),Vector3(-s*1.18,-0.22,0.63),0.422,1.04,COAL,SLAG)
	c.rock(Vector3(-s*1.18,-0.22,0.63),Vector3(-s*0.69,-0.74,0.71),0.344,1.22,SLAG,COAL)
	return c.finish()

func _foot(c: Foundry) -> ArrayMesh:
	c.rock(Vector3(0,0.03,0.04),Vector3(0,0.96,-0.23),1.01,1.07,COAL,SLAG)
	for i in 3:
		var x := (i-1)*0.64
		c.rock(Vector3(x,0.46,0.27),Vector3(x*1.14,0.23,1.48-x*x*0.51),0.424,0.64,SLAG,COAL)
	return c.finish()

func _span(part: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var axis := b-a
	var side := Vector3.RIGHT if absf(axis.normalized().x) < 0.94 else Vector3.UP
	var front := axis.cross(side).normalized()
	part.transform = Transform3D(Basis(front.cross(axis.normalized()),front,axis),a)

func _limbs(i: int, age: float, lift: float, strike: float, fury: float, ground) -> void:
	var s := i*2-1
	var phase := age*2.56+i*PI
	var sway := sin(phase)
	var foot := Vector3(s*1.86,0,-0.24+0.53*s+0.15*sway)
	var impact := Vector3(s*2.49,0,3.54)
	if ground:
		var world := to_global(foot)
		world.y = ground.height_at(world)
		foot = to_local(world)
		world = to_global(impact)
		world.y = ground.height_at(world)
		impact = to_local(world)
	foot.y += 0.26*pow(maxf(0,cos(phase)),4)*(1.0-lift)
	_legs[i*2+1].position = foot
	_legs[i*2+1].rotation.y = s*0.29
	_span(_legs[i*2],_trunk.transform*Vector3(s*1.46,-0.34,-0.49),foot+Vector3(0,0.41,0))
	var shoulder := _trunk.transform*Vector3(s*2.32,1.37,0.12)
	var elbow := Vector3(s*(4.03+0.18*sway),3.12+0.22*cos(phase),0.38+0.29*sway)
	var fist := Vector3(s*(3.74+0.24*sway),1.49+0.24*sway+0.22*fury,2.14+0.37*cos(phase))
	elbow = elbow.lerp(Vector3(s*4.56,5.51,0.15),lift).lerp(Vector3(s*3.51,2.41,1.46),strike)
	fist = fist.lerp(Vector3(s*3.78,7.23+0.29*s,1.72),lift).lerp(impact+Vector3.UP*1.05,strike)
	fist.z += 4.62*strike*(1.0-strike)
	_span(_arms[i*3],shoulder,elbow)
	_span(_arms[i*3+1],elbow,fist)
	_arms[i*3+2].position = fist
	_arms[i*3+2].rotation = Vector3(0.13+0.16*sway-1.2*lift+0.26*strike,-s*0.21,s*(0.11+0.37*lift))

func pose(age: float, windup: float, strike: float, target: Vector3, frenzy: bool, hit: float, ground = null) -> void:
	var fury := 1.0 if frenzy else 0.0
	var lift := windup*(1.0-strike)
	var breath := sin(age*2.56)
	var charge := maxf(windup,strike)
	_trunk.position = Vector3(0.134*breath,3.05+0.096*cos(age*2.56)+0.29*lift-0.31*strike,-0.19*hit)
	_trunk.rotation = Vector3(0.048*breath-0.148*lift+0.22*strike,0.052*sin(age*1.28),0.038*breath)
	_head.position = HEAD+Vector3(0.093*breath,0.085*cos(age*2.56)+0.18*lift-0.29*strike,0.11*strike-0.23*hit)
	_head.rotation = Vector3(0.124+0.047*breath-0.27*lift+0.17*strike-0.14*hit,clampf(atan2(target.x,target.z),-0.32,0.32),0.04*breath+0.16*hit)
	_jaw.rotation.x = 0.056+0.047*breath+0.35*lift+0.091*fury+0.03*sin(age*13.47)
	_skin.set_shader_parameter("pulse",Vector3(charge,fury,hit))
	_skin.set_shader_parameter("age",age)
	for i in 2:
		_limbs(i,age,lift,strike,fury,ground)
	for i in _sparks.size():
		var t := fposmod(age*(0.75+0.19*sin(i*4.19))+i*0.381,1.0)
		var drift := Vector3(0.68*sin(7.4*i+age),1.81+1.53*charge,0.66*cos(i*1.81))
		_sparks[i].position = _trunk.transform*_vents[i%_vents.size()]+drift*t
		_sparks[i].rotation = Vector3(t*4.0,0,t*cos(i*1.16))
		_sparks[i].scale = Vector3.ONE*(0.017+sin(PI*t)*(0.68+charge))
