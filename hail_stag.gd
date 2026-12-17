extends Node3D

const Carving = preload("res://worm_tissue.gd")
const BONE := Color("d2b88b")
const ASH := Color("87705b")
const HORN := Color("53362a")
const MARROW := Color("581c1b")
const TAR := Color("10080b")
const BLOOD := Color("8c0d15")
const RUBY := Color("ed1612")
const ICE := Color("ffda9a")
const HEAD := Vector3(0,4.35,2.4)
const HIDE := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 pulse;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec2 uv = p.xy + vec2(0.61,-0.42)*p.z;
	float decay = texture(grain,uv*0.098).r;
	float grain_line = texture(grain,uv*vec2(0.93,0.083)+decay*0.21).r;
	float grit = texture(grain,p.zy*0.67+p.xy*0.51).r;
	float pore = texture(grain,uv*2.7).r;
	float bone = smoothstep(0.12,0.32,COLOR.g);
	float pits = smoothstep(0.59,0.73,grit+0.36*(pore-0.5));
	float stain = smoothstep(0.53,0.68,decay*0.61+grain_line*0.39+0.07*(grit-0.5));
	float wet = max((1.0-bone)*smoothstep(0.06,0.32,COLOR.r),stain*bone);
	float relief = 0.022*grit + 0.016*grain_line + 0.007*pore - 0.027*pits*bone;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy,NORMAL);
	vec3 b = cross(NORMAL,dx);
	float det = dot(dx,a);
	vec3 slope = (dFdx(relief)*a+dFdy(relief)*b)*sign(det)/max(abs(det),0.0000001);
	NORMAL = normalize(NORMAL-slope*(1.0-COLOR.a));
	vec3 skin = COLOR.rgb * (0.28 + 0.6*grit + 0.46*grain_line + 0.24*pore);
	skin *= mix(vec3(1.0),vec3(0.38,0.13,0.1),stain*bone);
	skin *= 1.0 - 0.66*pits*bone;
	float edge = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	ALBEDO = skin;
	ROUGHNESS = clamp(0.53+0.26*pore-0.41*wet+0.17*pits-0.26*COLOR.a,0.18,0.93);
	SPECULAR = 0.24+0.35*wet;
	EMISSION = skin*0.085 + edge*vec3(0.065,0.075,0.085)*(bone+wet);
	EMISSION += COLOR.a*COLOR.rgb*(1.15+pulse.x*1.9+pulse.y*0.68);
	EMISSION += vec3(0.8,0.015,0.04)*(pulse.y*0.32*wet+pulse.x*edge*0.5)+pulse.z*vec3(0.69,0.32,0.25);
}
"""

var _skin: ShaderMaterial
var _chest := Node3D.new()
var _skull := Node3D.new()
var _jaw := Node3D.new()
var _legs: Array[MeshInstance3D] = []
var _sources: Array[Vector3] = []
var _drops: Array[MeshInstance3D] = []

func _init() -> void:
	var c := Carving.new()
	_skin = c.material
	var grain: Texture2D = _skin.get_shader_parameter("grain")
	_skin.shader = Shader.new()
	_skin.shader.code = HIDE
	_skin.set_shader_parameter("grain",grain)
	add_child(_chest)
	add_child(_skull)
	_skull.add_child(_jaw)
	_ribs(c)
	c.attach(_chest)
	_mask(c)
	c.attach(_skull)
	_mandible(c)
	c.attach(_jaw)
	var thigh := _bone(c,true)
	var shin := _bone(c,false)
	for s: int in [-1,1]:
		c.grow([Vector4(s*0.105,0.52,-0.07,0.04),Vector4(s*0.12,0.34,0,0.17),Vector4(s*0.175,0.06,0.11,0.17),Vector4(s*0.165,0.01,0.16,0.15),Vector4(s*0.16,0,0.16,0.01)],MARROW,TAR,1.93,9)
	var hoof := c.finish()
	for i in 4:
		for mesh: ArrayMesh in [thigh,shin,hoof]:
			var part := MeshInstance3D.new()
			part.mesh = mesh
			add_child(part)
			_legs.append(part)
	c.grow([Vector4(0,0,0,0.003),Vector4(0,-0.21,0,0.045),Vector4(0,-0.31,0,0.081),Vector4(0,-0.36,0,0.061),Vector4(0,-0.39,0,0.002)],BLOOD,RUBY,1,8,0.37)
	var drop := c.finish()
	for source in _sources:
		var shard := MeshInstance3D.new()
		shard.mesh = drop
		add_child(shard)
		_drops.append(shard)
	pose(0,0,0,Vector3.ZERO,false,0)

func _ribs(c: Carving) -> void:
	c.grow([Vector4(0,0.12,-2.81,0.12),Vector4(0,0.22,-2.22,0.91),Vector4(0,0.36,-1.62,0.94),Vector4(0,0.23,-0.84,0.67),Vector4(0,0.12,0.44,1.06),Vector4(0,0.04,1.33,1.23),Vector4(0,0.53,1.79,0.87),Vector4(0,1.32,2.22,0.63)],TAR,BLOOD,1.14,20)
	c.grow([Vector4(0,1.04,-2.47,0.13),Vector4(0,1.16,-1.13,0.25),Vector4(0,1.39,0.64,0.34),Vector4(0,1.52,1.61,0.53),Vector4(0,1.53,2.39,0.32)],MARROW,ASH)
	for i in 12:
		var z := -2.31+i*0.321
		var y := 1.07+i*0.036
		c.grow([Vector4(0,y-0.25,z,0.16),Vector4(0,y+0.1,z,0.23),Vector4(0,y+0.23+i*0.056,z-0.29,0.083),Vector4(0,y+0.41+i*0.071,z-0.54,0.005)],MARROW,BONE,0.83,8)
	for s: int in [-1,1]:
		for i in 9:
			var z := 1.61-0.403*i
			var r := (1.51-0.49*smoothstep(3,8,i))*s
			var y := 1.41-0.04*i
			c.grow([Vector4(0,y,z,0.134),Vector4(r*0.69,y-0.26,z-0.17,0.17),Vector4(r,y-1.08,z-0.12,0.153),Vector4(r*0.94,-0.37,z,0.107),Vector4(r*0.65,-0.91+i*0.057,z+0.16,0.098),Vector4(r*0.17,-1.26+i*0.097,z+0.28,0.014)],BONE,ASH,0.84,10)
		c.grow([Vector4(s*0.49,1.15,1.19,0.26),Vector4(s*1.08,0.92,1.25,0.56),Vector4(s*1.28,0.47,1.42,0.63),Vector4(s*1.32,-0.39,1.68,0.39),Vector4(s*1.17,-0.96,1.78,0.04)],HORN,MARROW,0.81,15)
		for i in 8:
			var t := i/7.0
			var x := s*(0.14+t*1.23)
			var z := 2.43-t*0.41
			c.grow([Vector4(x*0.5,1.39,1.81,0.08),Vector4(x,0.65,z-0.12,0.17),Vector4(x*0.96,0.05,z,0.14),Vector4(x*0.72,-0.51,z-0.13,0.105),Vector4(x*0.41,-1.33+t*0.53,1.76,0.024)],MARROW,BLOOD,0.74,9)
			c.grow([Vector4(x*0.54,1.1,2.01,0.01),Vector4(x,0.54,z+0.036,0.04),Vector4(x*0.96,0.04,z+0.085,0.036),Vector4(x*0.67,-0.59,z-0.07,0.013),Vector4(x*0.42,-1.27+t*0.51,1.8,0.004)],ASH,MARROW,0.78,6)
		for i in 32:
			var t := i/31.0
			var x := s*(1.13+0.49*sin(PI*t))
			var z := 1.87-t*2.53
			var y := 0.81+0.24*cos(1.7*i)
			var length := 1.11+0.43*sin(i*3.76+s)+0.29*cos(i*1.34)
			c.grow([Vector4(x*0.54,1.17,z,0.041),Vector4(x*0.91,y,z,0.161),Vector4(x,y-0.4,z-0.12,0.123),Vector4(x*1.04,y-length*0.8,z-0.23,0.072),Vector4(x*1.02,y-length,z-0.43,0.003)],HORN,TAR if i%4 else MARROW,0.54,6)

func _antler(c: Carving, s: int) -> void:
	var root := Vector3(s*0.71,0.77,-0.31)
	var beam: Array[Vector4] = []
	for i in 17:
		var t := i/16.0
		var p := root.bezier_interpolate(Vector3(s*1.37,3.54,-1.53),Vector3(s*5.08,1.66,-1.09),Vector3(s*5.36,4.6+s*0.16,0.74),t)
		p.y += 0.073*sin(15*t+s)
		beam.append(Vector4(p.x,p.y,p.z,0.008+(0.371+0.026*sin(33*t))*pow(1.0-t,0.64)))
	c.grow(beam,HORN,BONE,1.21,16)
	for i in 7:
		var a := TAU*i/7.0
		var ridge: Array[Vector4] = []
		for j in 10:
			var b := beam[j]
			var r := b.w*(1.0+0.07*sin(i+j))
			ridge.append(Vector4(b.x-s*cos(a)*r*0.45,b.y+cos(a)*r,b.z+sin(a)*r,r*(0.24-j*0.025)))
		c.grow(ridge,ASH,HORN,0.89,6)
	for i in 7:
		var b := beam[2+i*2]
		var out := s*(0.5-0.245*(i%3))
		var h := 1.14+0.64*sin(i*0.6)+0.41*cos(i*3.1+s*0.33)
		var f := 1.0 if i%2 == 0 else -1.0
		var crown := Vector3(b.x-out,b.y+h,b.z+f*0.9)
		c.grow([Vector4(b.x,b.y,b.z,b.w*0.93),Vector4(b.x-out*0.26,b.y+h*0.21,b.z+0.19*f,0.183),Vector4(b.x-out*0.81,b.y+h*0.5,b.z+0.47*f,0.141),Vector4(crown.x,b.y+h*0.76,b.z+0.69*f,0.108),Vector4(crown.x+out*0.19,crown.y,crown.z,0.061),Vector4(crown.x+s*0.29,crown.y+0.49,crown.z+0.29*f,0.003)],HORN,BONE,0.93,11,0.12)
		if i%2 == 0:
			c.grow([Vector4(b.x-out*0.41,b.y+0.37,b.z+0.24*f,0.146),Vector4(b.x+s*0.46,b.y+0.84,b.z+0.7,0.091),Vector4(b.x+s*0.72,b.y+1.53,b.z+1.16,0.003)],MARROW,BONE,1,8)
		var drop := Vector3(b.x,b.y-0.55-0.66*absf(sin(i*1.71+s)),b.z+0.15)
		c.grow([Vector4(b.x,b.y,b.z,0.103),Vector4(b.x+0.043*f,b.y-0.27,b.z+0.09,0.093),Vector4(b.x,drop.y+0.17,drop.z,0.029),Vector4(drop.x,drop.y+0.05,drop.z,0.05),Vector4(drop.x,drop.y,drop.z,0.003)],MARROW,BLOOD,0.8,8,0.41)
		_sources.append(drop)

func _mask(c: Carving) -> void:
	c.grow([Vector4(0,0.31,-1.11,0.1),Vector4(0,0.32,-0.68,0.89),Vector4(0,0.34,-0.32,1.09),Vector4(0,0.42,0.14,1.02),Vector4(0,0.51,0.45,0.71),Vector4(0,0.36,0.73,0.41),Vector4(0,0.16,0.95,0.27),Vector4(0,-0.22,1.27,0.18)],HORN,BONE,0.84,26)
	c.grow([Vector4(0,0.24,0.52,0.19),Vector4(0,-0.12,0.86,0.32),Vector4(0,-0.47,1.27,0.387),Vector4(0,-0.65,1.55,0.35),Vector4(0,-0.71,1.71,0.26),Vector4(0,-0.72,1.78,0.012)],MARROW,TAR,0.79,18)
	for s: int in [-1,1]:
		_antler(c,s)
		c.grow([Vector4(s*0.78,0.41,-0.38,0.18),Vector4(s*1.35,0.58,-0.57,0.29),Vector4(s*1.66,0.69,-0.74,0.33),Vector4(s*2.01,0.83,-1.03,0.185),Vector4(s*2.29,1.03,-1.31,0.009)],MARROW,HORN,0.41,12)
		c.grow([Vector4(s*0.75,0.24,0.11,0.35),Vector4(s*0.77,0.24,0.39,0.49),Vector4(s*0.76,0.21,0.59,0.454),Vector4(s*0.75,0.19,0.66,0.32),Vector4(s*0.76,0.19,0.68,0.01)],TAR,TAR,0.91,20)
		c.grow([Vector4(s*0.73,0.19,0.58,0.13),Vector4(s*0.73,0.19,0.71,0.165),Vector4(s*0.73,0.19,0.81,0.118),Vector4(s*0.73,0.19,0.85,0.018)],MARROW,RUBY,0.83,16,0.94)
		c.grow([Vector4(s*0.73,0.19,0.82,0.046),Vector4(s*0.73,0.19,0.863,0.048),Vector4(s*0.73,0.19,0.87,0.003)],RUBY,ICE,1.34,10,1)
		c.grow([Vector4(s*0.12,0.34,0.94,0.098),Vector4(s*0.41,0.46,0.98,0.161),Vector4(s*0.74,0.66,0.84,0.213),Vector4(s*1.01,0.75,0.59,0.223),Vector4(s*1.19,0.71,0.36,0.123),Vector4(s*1.26,0.4,0.22,0.081)],BONE,ASH,0.89,14)
		c.grow([Vector4(s*1.07,0.68,0.33,0.113),Vector4(s*1.21,0.39,0.52,0.143),Vector4(s*1.18,0.08,0.63,0.137),Vector4(s*1.04,-0.14,0.72,0.166),Vector4(s*0.78,-0.27,0.86,0.122),Vector4(s*0.49,-0.23,1.02,0.097),Vector4(s*0.31,0.09,1.09,0.091)],ASH,BONE,1.18,12)
		c.grow([Vector4(s*1.09,-0.11,0.42,0.142),Vector4(s*0.87,-0.29,0.72,0.211),Vector4(s*0.64,-0.41,0.97,0.166),Vector4(s*0.51,-0.61,1.29,0.139),Vector4(s*0.43,-0.76,1.56,0.136),Vector4(s*0.32,-0.88,1.74,0.113),Vector4(s*0.05,-0.94,1.79,0.046)],ASH,BONE,1.15,12)
		c.grow([Vector4(s*0.49,1.11,0.02,0.104),Vector4(s*0.32,0.88,0.46,0.216),Vector4(s*0.19,0.62,0.78,0.201),Vector4(s*0.135,0.31,1.01,0.169),Vector4(s*0.127,-0.02,1.28,0.149),Vector4(s*0.17,-0.24,1.48,0.092),Vector4(s*0.26,-0.51,1.73,0.012)],ASH,BONE,0.78,14)
		c.grow([Vector4(s*0.22,-0.08,1.13,0.08),Vector4(s*0.33,-0.31,1.38,0.13),Vector4(s*0.38,-0.57,1.61,0.096),Vector4(s*0.35,-0.79,1.75,0.076),Vector4(s*0.28,-0.89,1.75,0.054)],ASH,BONE,0.88,11)
		c.grow([Vector4(s*0.76,-0.27,0.68,0.056),Vector4(s*0.59,-0.51,1.002,0.126),Vector4(s*0.43,-0.77,1.46,0.112),Vector4(s*0.29,-0.91,1.69,0.099),Vector4(0,-0.94,1.74,0.051)],MARROW,BLOOD,0.87,10)
		c.grow([Vector4(s*0.42,-0.61,1.45,0.104),Vector4(s*0.49,-0.81,1.57,0.151),Vector4(s*0.53,-1.01,1.61,0.122),Vector4(s*0.56,-1.24,1.58,0.083),Vector4(s*0.53,-1.44,1.49,0.046),Vector4(s*0.46,-1.58+s*0.054,1.37,0.003)],HORN,BONE,0.92,12)
		for i in 6:
			var x := s*(0.081+0.133*i)
			var z := 1.76-0.047*i*i
			var y := -0.927+0.019*i*i
			var length := 0.163+0.071*sin(2.3*i+s)
			c.grow([Vector4(x,y+0.09,z-0.056,0.071),Vector4(x,y,z,0.078),Vector4(x,y-0.64*length,z+0.018,0.056),Vector4(x*0.93,y-length,z-0.031,0.008)],ASH,BONE,1,9)

func _mandible(c: Carving) -> void:
	c.grow([Vector4(0,-0.27,0.22,0.43),Vector4(0,-0.65,0.69,0.49),Vector4(0,-1.04,1.13,0.38),Vector4(0,-1.22,1.36,0.27),Vector4(0,-1.3,1.5,0.046)],TAR,BLOOD,0.49,16)
	for s: int in [-1,1]:
		c.grow([Vector4(s*0.91,0,-0.05,0.16),Vector4(s*0.92,-0.43,0.22,0.257),Vector4(s*0.74,-0.76,0.55,0.193),Vector4(s*0.53,-1.1,0.97,0.126),Vector4(s*0.33,-1.36,1.41,0.156),Vector4(s*0.21,-1.38,1.53,0.152),Vector4(0,-1.37,1.56,0.094)],MARROW,BONE,1.19,13)
		for i in 6:
			var x := s*(0.071+0.099*i)
			var y := -1.32+i*i*0.012
			var z := 1.57-0.023*i*i
			c.grow([Vector4(x,y,z,0.062),Vector4(x,y+0.104,z+0.032,0.053),Vector4(x,y+0.196+0.04*cos(i+s),z+0.012,0.004)],ASH,BONE,1,8)

func _bone(c: Carving, upper: bool) -> ArrayMesh:
	var r := 0.47 if upper else 0.226
	c.grow([Vector4(0,0,-0.15,0.029),Vector4(0,0,0,r),Vector4(0,0,0.23,r*1.05),Vector4(0,-0.03,0.43,r*0.86),Vector4(0,-0.04,0.68,r*0.54),Vector4(0,0,0.88,0.178),Vector4(0,0,0.97,0.239),Vector4(0,0,1.05,0.185),Vector4(0,0,1.11,0.011)],MARROW,ASH,1.14,15)
	for i in 9:
		var a := TAU*i/9.0
		var x := r*cos(a)
		var y := r*sin(a)
		var width := r*(0.22+0.074*cos(i*3.0))
		c.grow([Vector4(x*0.72,y*0.72,0,width),Vector4(x,y*1.1,0.22,width*1.4),Vector4(x*0.83,y*0.9-0.029,0.47,width),Vector4(x*0.54,y*0.57-0.04,0.68,width*0.48),Vector4(0.173*cos(a),0.213*sin(a),0.98,0.036)],BLOOD if i%3 else HORN,ASH if i%2 else MARROW,0.86,7)
	return c.finish()

func _span(part: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var axis := b-a
	var right := Vector3.BACK.cross(axis).normalized()
	part.transform = Transform3D(Basis(right,axis.normalized().cross(right),axis),a)

func pose(age: float, windup: float, strike: float, target: Vector3, frenzy: bool, hit: float, ground = null) -> void:
	var fury := 1.0 if frenzy else 0.0
	var rear := windup*(1.0-strike)
	var breath := sin(age*2.91)
	var aim := clampf(atan2(target.x,target.z),-0.25,0.25)
	_chest.position = Vector3(0.094*sin(age*1.65),3.05+0.084*breath+0.13*rear-0.15*strike,-0.12*hit)
	_chest.rotation = Vector3(-0.09*rear+0.11*strike,0,0.038*sin(age*2.25))
	_skull.position = HEAD+Vector3(0.104*sin(age*1.73),0.082*breath+0.24*rear-0.16*strike,0.25*strike-0.19*hit)
	_skull.rotation = Vector3(0.053*breath-0.48*rear+0.63*strike-0.116*hit,aim+0.082*sin(age*1.88),0.059*cos(age*2.09)+0.14*hit+0.14*rear*sin(8*age))
	_jaw.rotation.x = 0.046+0.041*breath+0.25*rear+0.116*fury+0.113*strike
	_skin.set_shader_parameter("pulse",Vector3(maxf(windup,strike),fury,hit))
	for i in 4:
		var s := -1 if i < 2 else 1
		var front := 1 if i%2 == 0 else -1
		var phase := age*3.68+PI*i*0.5
		var step := pow(maxf(0,sin(phase)),3.0)*(1.0-strike)
		var hip := _chest.transform*Vector3(s*1.08,0.28,1.57*front-0.16)
		var foot := Vector3(s*(1.65+0.17*front),0,2.04*front+0.293*cos(phase)+s*0.24)
		if ground:
			var world := to_global(foot)
			world.y = ground.height_at(world)
			foot = to_local(world)
		foot.y += (0.32+0.24*fury)*step+maxi(front,0)*rear*0.72
		var knee := hip.lerp(foot,0.51)+Vector3(s*0.186,0.17*step,front*0.68+0.144*sin(phase))
		_span(_legs[i*3],hip,knee)
		_span(_legs[i*3+1],knee,foot+Vector3(0,0.39,-0.066))
		_legs[i*3+2].position = foot
		_legs[i*3+2].rotation = Vector3(0.22*step,s*0.18,0)
	for i in _drops.size():
		var t := fposmod(age*0.81+i*0.382,1.0)
		_drops[i].position = _skull.transform*_sources[i]+Vector3.DOWN*t*t*4.8
		_drops[i].scale = Vector3.ONE*(0.03+sin(t*PI)*1.24)
