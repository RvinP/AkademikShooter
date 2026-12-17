extends Node3D

const HEAD := Vector3(0,4.35,2.4)
const HIDE := Color("163933")
const MOSS := Color("66834a")
const THROAT := Color("bbb469")
const INK := Color("090812")
const GUM := Color("862533")
const IVORY := Color("fffaca")
const BILE := Color("dfff25")
const TISSUE = preload("res://worm_tissue.gd")
const NECKS := [Vector3(1.95,7.53,-0.45),Vector3(4.65,5.51,0.93),Vector3(3.55,2.86,2.72)]

const SCALES := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 pulse;
uniform bool coil;
uniform bool neck;
uniform vec3 root;
uniform vec3 bend;
uniform vec3 nape;
uniform vec3 end_point;
varying vec3 skin;
void vertex() {
	skin = VERTEX;
	if (neck) {
		float t = VERTEX.y / 7.0;
		vec3 a = mix(mix(root,bend,t),mix(bend,nape,t),t);
		vec3 b = mix(mix(bend,nape,t),mix(nape,end_point,t),t);
		vec3 axis = normalize(b-a);
		vec3 z = normalize(cross(vec3(1.,0.,0.),axis));
		mat3 frame = mat3(cross(axis,z),axis,z);
		VERTEX = mix(a,b,t) + frame * vec3(VERTEX.x,0.,VERTEX.z);
		NORMAL = frame * NORMAL;
	} else if (coil) {
		float curl = pulse.w * 2.1 + skin.x * 1.6 + skin.z * 1.1 + skin.y;
		VERTEX.xz += vec2(sin(curl),cos(curl)) * (0.12 + pulse.y * 0.06);
		VERTEX.y += 0.09 * cos(curl + skin.z) + 0.12 * pulse.x;
	}
}
void fragment() {
	vec2 uv = vec2(skin.x+0.64*skin.z,skin.y-0.43*skin.z);
	float stain = texture(grain,uv*0.18).r;
	float pore = texture(grain,uv*2.7).r;
	vec2 row = uv * vec2(5.3,7.0) + 0.32*stain;
	row.x += 0.5*mod(floor(row.y),2.);
	vec2 cell = fract(row)-0.5;
	float plate = 1.0-smoothstep(0.37,0.53,length(cell*vec2(1.0,0.8)));
	float scaled = smoothstep(0.01,0.12,COLOR.g-COLOR.r)*(1.0-COLOR.a);
	float lichen = smoothstep(0.55,0.72,stain+0.14*pore);
	vec3 tint = COLOR.rgb*(0.47+0.48*stain+0.31*pore+scaled*(0.4*plate-0.31));
	tint += scaled*lichen*vec3(0.18,0.12,0.016);
	NORMAL = normalize(NORMAL + scaled*vec3(cell*plate,0.0)*0.34);
	float rim = pow(1.0-abs(dot(NORMAL,VIEW)),2.8);
	float swell = 0.75+0.25*sin(5.8*pulse.w-5.0*skin.y+stain);
	ALBEDO = tint;
	ROUGHNESS = 0.2+0.21*pore-0.09*scaled*plate;
	SPECULAR = 0.58;
	EMISSION = tint*0.21 + rim*vec3(0.12,0.32,0.21)*(0.42+stain);
	EMISSION += COLOR.a*COLOR.rgb*(1.55+1.6*pulse.x+0.65*pulse.y)*swell;
	EMISSION += scaled*lichen*plate*vec3(0.34,0.51,0.01)*(0.18+0.52*pulse.x+0.36*pulse.y);
	EMISSION += pulse.z*vec3(0.69,0.49,0.18)*(0.6+rim);
}
"""

class Viper:
	var skull: MeshInstance3D
	var jaw: MeshInstance3D
	var tongue: MeshInstance3D
	var neck: ShaderMaterial

var _heads: Array[Viper] = []
var _skin: ShaderMaterial
var _coils: ShaderMaterial
var _light := OmniLight3D.new()

func _part(parent: Node3D, mesh: ArrayMesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	parent.add_child(part)
	return part

func _init() -> void:
	var flesh := TISSUE.new()
	_skin = flesh.material
	var grain: Texture2D = _skin.get_shader_parameter("grain")
	_skin.shader = Shader.new()
	_skin.shader.code = SCALES
	_skin.set_shader_parameter("grain",grain)
	_coils = _skin.duplicate()
	_coils.set_shader_parameter("coil",true)
	_part(self,_knot(flesh)).material_override = _coils
	var tube := _neck(flesh)
	var skull := _skull(flesh)
	var jaw := _jaw(flesh)
	var tongue := _fork(flesh)
	for i in 7:
		var snake := Viper.new()
		snake.skull = _part(self,skull)
		snake.jaw = _part(snake.skull,jaw)
		snake.jaw.position = Vector3(0,-0.29,-0.37)
		snake.tongue = _part(snake.jaw,tongue)
		snake.tongue.position = Vector3(0,0.18,1.31)
		if i == 0:
			_part(snake.skull,_hood(flesh))
		else:
			snake.skull.scale = Vector3.ONE*(0.54+0.055*((i-1)%3))
			var neck := _part(self,tube)
			neck.custom_aabb = AABB(Vector3(-7,-1,-6),Vector3(14,12,13))
			snake.neck = _skin.duplicate()
			snake.neck.set_shader_parameter("neck",true)
			neck.material_override = snake.neck
		_heads.append(snake)
	_light.light_color = BILE
	_light.omni_range = 5.3
	_light.position = HEAD+Vector3(0,-0.42,1.17)
	add_child(_light)
	pose(0.0,0.0,0.0,Vector3.ZERO,false,0.0)

func _knot(f: TISSUE) -> ArrayMesh:
	var coil: Array[Vector4] = []
	for i in 113:
		var t := i/112.0
		var a := t*TAU*2.56+0.75
		var r := 3.34-1.6*t+0.43*sin(3.0*a)+0.87*exp(-13.0*t)
		var y := 0.49+2.35*t+0.33*sin(2.0*a+0.1)
		coil.append(Vector4(sin(a)*r,y,cos(a)*r*0.85,0.01+smoothstep(0,0.19,t)*(0.86+0.46*t)))
	f.grow(coil,MOSS,HIDE,1.0,23)
	f.grow([Vector4(0,0.21,-0.43,1.34),Vector4(0,1.72,-0.38,2.35),Vector4(0,3.04,-0.47,2.58),Vector4(0,4.17,-0.54,1.83),Vector4(0,4.62,0.62,1.42),Vector4(0,4.27,2.16,1.06)],HIDE,MOSS,0.95,31)
	for i in 9:
		var t := i/8.0
		var y := 0.54+2.7*t
		var z := 2.92-0.82*t+0.14*cos(5.0*t)
		var w := 1.31-0.41*t
		f.grow([Vector4(-w,y+0.16,z-0.73,0.15),Vector4(-0.74*w,y,z-0.17,0.22),Vector4(0,y-0.18,z,0.28),Vector4(0.74*w,y,z-0.17,0.22),Vector4(w,y+0.16,z-0.73,0.15)],MOSS,THROAT,1.0,10)
	for s: int in [-1,1]:
		for i in 13:
			var t := i/12.0
			var x := s*(1.22+1.43*sin(t*PI))
			var y := 0.7+t*3.23
			var z := 1.72+0.57*cos(t*4.77)
			f.grow([Vector4(x*0.48,y-0.41,0,0.45),Vector4(x*0.87,y,z*0.8,0.41),Vector4(x,y+0.21,z,0.22),Vector4(x+s*0.34,y+0.57,z-0.08,0.011)],HIDE,MOSS,0.7,9)
			f.grow([Vector4(x*0.78,y,z*0.62,0.02),Vector4(x*0.96,y+0.12,z+0.06,0.13),Vector4(x+s*0.11,y+0.32,z+0.09,0.006)],MOSS,BILE,0.67,8,0.91)
	return f.finish()

func _neck(f: TISSUE) -> ArrayMesh:
	var spine: Array[Vector4] = []
	for i in 36:
		var t := i/35.0
		spine.append(Vector4(0,7*t,0,0.42+0.38*(1.0-t)*(1.0-t)+0.16*smoothstep(0.74,1.0,t)))
	f.grow(spine,HIDE,MOSS,1.0,20)
	for i in 19:
		var y := 0.24+0.35*i
		var t := y/7.0
		var r := 0.42+0.38*(1.0-t)*(1.0-t)+0.16*smoothstep(0.74,1.0,t)
		f.grow([Vector4(-r*0.78,y,r*0.48,0.05),Vector4(-0.37*r,y-0.06,r*0.86,0.15),Vector4(0,y-0.13,r,0.16),Vector4(0.37*r,y-0.06,r*0.86,0.15),Vector4(r*0.78,y,r*0.48,0.05)],MOSS,THROAT,0.91,8)
		for s: int in [-1,1]:
			f.grow([Vector4(s*r*0.54,y,r*0.62,0.02),Vector4(s*r*0.89,y+0.04,r*0.51,0.083),Vector4(s*r,y+0.22,0.06,0.009)],MOSS,BILE,0.79,7,0.72)
			if i%2 == 0:
				f.grow([Vector4(s*r*0.55,y,-r*0.35,0.16),Vector4(s*r*0.92,y+0.1,-r*0.66,0.13),Vector4(s*(r+0.22),y+0.29,-r,0.006)],HIDE,THROAT,0.72,7)
	return f.finish()

func _hood(f: TISSUE) -> ArrayMesh:
	for s: int in [-1,1]:
		for i in 14:
			var t := i/13.0
			var angle := -0.83+t*2.26
			var x := s*(2.18+0.2*sin(PI*t))*cos(angle)
			var y := 0.42+1.98*sin(angle)
			var z := -0.72-0.39*cos(angle)
			f.grow([Vector4(s*0.34,-0.09,-0.87,0.38),Vector4(x*0.62,y*0.51,-0.63,0.45),Vector4(x*0.92,y*0.86,z,0.29),Vector4(x,y,z-0.12,0.023)],HIDE,MOSS,0.68,9)
			f.grow([Vector4(x*0.59,y*0.57,-0.49,0.1),Vector4(x*0.81,y*0.74,z+0.21,0.14),Vector4(x,y,z,0.071),Vector4(x*(1.14+0.14*(i%2)),y*1.17,z-0.31,0.007)],HIDE,THROAT,0.77,8)
			f.grow([Vector4(x*0.65,y*0.61,-0.49,0.011),Vector4(x*0.8,y*0.76,z+0.33,0.078),Vector4(x*0.94,y*0.94,z+0.18,0.015)],MOSS,BILE,0.63,7,1.0)
	return f.finish()

func _skull(f: TISSUE) -> ArrayMesh:
	f.grow([Vector4(0,0.08,-1.13,0.52),Vector4(0,0.31,-0.56,1.18),Vector4(0,0.51,0.01,1.39),Vector4(0,0.5,0.55,1.21),Vector4(0,0.37,1.08,0.85),Vector4(0,0.28,1.41,0.66),Vector4(0,0.27,1.54,0.32),Vector4(0,0.27,1.55,0.015)],HIDE,MOSS,0.57,30)
	f.grow([Vector4(0,-0.21,-0.74,0.81),Vector4(0,-0.25,0.06,1.03),Vector4(0,-0.24,0.45,0.89),Vector4(0,-0.21,0.55,0.02)],GUM,INK,0.78,22)
	f.grow([Vector4(0,-0.05,0.27,0.96),Vector4(0,0.01,1.03,0.89),Vector4(0,0.03,1.34,0.63),Vector4(0,0.04,1.46,0.02)],GUM,Color("bf5351"),0.2,22)
	for s: int in [-1,1]:
		f.grow([Vector4(s*0.73,-0.32,-0.68,0.44),Vector4(s*1.05,0.03,-0.1,0.55),Vector4(s*0.99,0.15,0.54,0.36),Vector4(s*0.76,0.06,1.08,0.13)],HIDE,MOSS,0.88,14)
		f.grow([Vector4(s*0.87,0.57,0.33,0.38),Vector4(s*0.83,0.58,0.85,0.42),Vector4(s*0.8,0.56,1.02,0.28),Vector4(s*0.78,0.54,1.06,0.01)],HIDE,INK,0.83,16)
		f.grow([Vector4(s*0.82,0.55,0.83,0.23),Vector4(s*0.79,0.54,1.04,0.275),Vector4(s*0.77,0.54,1.14,0.17),Vector4(s*0.76,0.54,1.17,0.008)],Color("e68f12"),BILE,0.72,18,1.7)
		f.grow([Vector4(s*0.76,0.36,1.115,0.002),Vector4(s*0.76,0.535,1.17,0.059),Vector4(s*0.76,0.72,1.108,0.002)],INK,INK,0.8,8)
		f.grow([Vector4(s*0.29,0.51,1.19,0.09),Vector4(s*0.65,0.76,1.03,0.19),Vector4(s*1.09,1.02,0.52,0.29),Vector4(s*1.37,1.38,0,0.152),Vector4(s*1.44,1.78,-0.38,0.008)],MOSS,THROAT,0.72,12)
		f.grow([Vector4(s*0.2,0.44,1.25,0.13),Vector4(s*0.33,0.42,1.5,0.123),Vector4(s*0.33,0.41,1.535,0.004)],HIDE,INK,0.57,10)
		f.grow([Vector4(s*0.69,0.23,1.03,0.185),Vector4(s*0.69,-0.04,1.23,0.21),Vector4(s*0.67,-0.36,1.34,0.155),Vector4(s*0.6,-0.77,1.33,0.084),Vector4(s*0.51,-1.09,1.14,0.008)],THROAT,IVORY,0.9,14,0.38)
		f.grow([Vector4(s*0.67,-0.25,1.46,0.028),Vector4(s*0.6,-0.76,1.39,0.036),Vector4(s*0.51,-1.09,1.15,0.023),Vector4(s*0.51,-1.27,1.14,0.009),Vector4(s*0.51,-1.36,1.14,0.05),Vector4(s*0.51,-1.42,1.14,0.006)],MOSS,BILE,0.96,7,1.35)
		for i in 7:
			var x := s*(0.086+0.17*i)
			var z := 1.38-0.71*x*x
			var h := 0.23+0.09*sin(2.2*i)+0.11*absf(x)
			f.grow([Vector4(x,0.07,z,0.09),Vector4(x,-0.09,z+0.023,0.08),Vector4(0.94*x,-h,z-0.065,0.005)],THROAT,IVORY,0.9,7,0.19)
	return f.finish()

func _jaw(f: TISSUE) -> ArrayMesh:
	f.grow([Vector4(0,0,-0.4,0.43),Vector4(0,0,0.28,1.1),Vector4(0,-0.09,1.18,0.91),Vector4(0,-0.06,1.61,0.62),Vector4(0,0,1.81,0.02)],HIDE,THROAT,0.32,22)
	f.grow([Vector4(0,0.19,0.12,0.8),Vector4(0,0.14,0.8,0.94),Vector4(0,0.12,1.46,0.71),Vector4(0,0.14,1.76,0.01)],INK,GUM,0.16,20)
	for s: int in [-1,1]:
		for i in 8:
			var a := i*0.19+0.1
			var x := s*0.89*sin(a)
			var z := 0.52+1.11*cos(a)
			f.grow([Vector4(x,0.02,z,0.077),Vector4(x,0.18,z,0.084),Vector4(x*0.91,0.33+0.19*sin(i*1.92),z-0.07,0.008)],THROAT,IVORY,1.0,7,0.18)
	return f.finish()

func _fork(f: TISSUE) -> ArrayMesh:
	f.grow([Vector4(0,0,-0.65,0.21),Vector4(0,0.17,0.05,0.23),Vector4(0,0.17,0.47,0.157),Vector4(0,0.04,0.84,0.1)],GUM,Color("fc5542"),0.39,10)
	for s: int in [-1,1]:
		f.grow([Vector4(0,0.07,0.78,0.092),Vector4(s*0.094,-0.012,0.99,0.076),Vector4(s*0.24,0.04,1.33,0.047),Vector4(s*0.29,0.23,1.57,0.004)],Color("fc5542"),BILE,0.52,8,0.56)
	return f.finish()

func _rear(snake: Viper, index: int, wave: float, lift: float, strike: float, target: Vector3, pulse: Vector4) -> void:
	var row := index%3
	var s := -1 if index < 3 else 1
	var point: Vector3 = NECKS[row]
	point.x = s*(point.x+0.48*sin(wave)+0.43*lift)
	point.y += 0.38*cos(1.31*wave)+0.57*lift
	point.z += 0.41*cos(wave)-0.85*lift
	var lunge := (target-point).limit_length(2.13)*strike
	point += lunge
	var nose := (target-point).normalized()
	snake.skull.position = point
	snake.skull.rotation = Vector3(clampf(-nose.y,0.22,0.69)-0.19*lift+0.09*sin(wave),clampf(nose.x,-0.53,0.53)+0.12*cos(wave),0.21*sin(wave*1.4)+s*0.07)
	var root := Vector3(1.25*s,2.21,-0.93+row*0.38)
	var bend := Vector3(s*(4.2+row+0.69*cos(wave)),3.9-row*1.31,-3.91+row*2.1)
	var nape := point+Vector3(s*(1.6*row-1.5+0.66*sin(wave)),1.28+0.53*sin(wave),-3.13)-lunge*0.56
	snake.neck.set_shader_parameter("root",root)
	snake.neck.set_shader_parameter("bend",bend)
	snake.neck.set_shader_parameter("nape",nape)
	snake.neck.set_shader_parameter("end_point",snake.skull.transform*Vector3(0,0,-0.51))
	snake.neck.set_shader_parameter("pulse",pulse)

func pose(age: float, windup: float, strike: float, target: Vector3, frenzy: bool, hit: float, _ground = null) -> void:
	var fury := 1.0 if frenzy else 0.0
	var lift := windup*(1.0-strike)
	var charge := maxf(windup,strike)
	var pulse := Vector4(charge,fury,hit,age)
	_skin.set_shader_parameter("pulse",pulse)
	_coils.set_shader_parameter("pulse",pulse)
	_light.light_energy = 0.33+charge*2.2+0.32*fury
	for i in _heads.size():
		var snake := _heads[i]
		var wave := age*(1.86+0.153*i)+2.32*i+fury*0.31*sin(age*6.2+i)
		if i == 0:
			snake.skull.position = HEAD
			snake.skull.rotation = Vector3(0.26+0.042*sin(wave)-0.21*lift+0.1*strike-0.12*hit,0.069*sin(wave*0.83),0.061*cos(wave)+0.14*hit)
		else:
			_rear(snake,i-1,wave,lift,strike,target,pulse)
		snake.jaw.rotation.x = 0.35+0.13*cos(wave*1.57)+0.35*lift+0.16*strike+0.09*fury-0.15*hit
		snake.tongue.rotation = Vector3(-0.29+0.21*sin(age*11+i),0.22*cos(age*9.3+i),0)
		snake.tongue.scale.z = 0.28+0.53*pow(0.5+0.5*cos(wave*2.2),3.0)+0.31*charge
