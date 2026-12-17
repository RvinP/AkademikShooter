extends Node3D

const TISSUE = preload("res://worm_tissue.gd")
const HEAD := Vector3(0,4.35,2.4)
const BODY := Vector3(0,3.05,0)
const NIGHT := Color("080714")
const SHALE := Color("343242")
const STEEL := Color("777287")
const ASH := Color("a49185")
const BRASS := Color("895326")
const GOLD := Color("ffbc50")
const FLAME := Color("ff510c")
const WHITE := Color("fff5ce")

const OBSIDIAN := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 pulse;
uniform bool pupil;
uniform bool feathers;
uniform bool shroud;
uniform bool spark;
varying vec3 stone;
void vertex() {
	stone = VERTEX;
	float age = pulse.w;
	if (feathers) {
		float gate = smoothstep(1.0,6.1,length(stone.xy));
		VERTEX.z += gate*(0.39+0.29*pulse.x)*sin(2.6*age+1.6*stone.y+stone.x);
		VERTEX.xy += gate*0.066*sin(5.1*age+stone.y*3.1+stone.x*2.7);
	} else if (shroud) {
		float fall = smoothstep(0.7,3.0,-stone.y);
		VERTEX.xz += fall*vec2(0.31*sin(3.1*age+stone.y*1.9+stone.z),0.4*cos(2.1*age+stone.x*2.0));
	} else if (spark) {
		float seed = floor(age*23.0);
		vec2 shift = sin(vec2(38.1,69.7)*stone.z+seed*vec2(7.43,4.13));
		VERTEX.xy += shift*stone.z*(1.0-stone.z)*1.24;
	}
}
void fragment() {
	vec2 uv = stone.xy+stone.z*vec2(0.51,-0.46);
	float soot = texture(grain,uv*0.32).r;
	float cut = texture(grain,uv*vec2(2.4,0.28)+0.093*soot).r;
	float gilt = smoothstep(0.08,0.32,COLOR.r-COLOR.b);
	float rim = pow(max(0.0,1.0-abs(dot(NORMAL,VIEW))),2.75);
	float heat = pulse.x+0.36*pulse.y;
	vec3 fire = vec3(1.0,0.219,0.015);
	vec3 tint = COLOR.rgb*(0.42+0.54*soot+0.62*cut);
	vec3 sheen = mix(vec3(0.16,0.19,0.32),vec3(0.56,0.21,0.039),gilt);
	vec3 glow = (sheen+0.21*heat*fire)*rim*(0.42+soot)+tint*(0.11+0.26*gilt);
	glow += COLOR.a*COLOR.rgb*(1.6+heat*1.75);
	if (pupil) {
		vec2 p = stone.xy;
		float sun = length(p);
		float scar = abs(p.y-0.09*p.x*p.x)+0.46*p.x*p.x;
		float radius = 0.39+0.059*sin(2.6*pulse.w)+0.15*heat-0.16*pulse.z;
		float lid = 1.0-smoothstep(radius-0.04,radius+0.025,scar);
		float flicker = texture(grain,vec2(atan(p.y,p.x)*0.63,sun-0.33*pulse.w)).r;
		float split = abs(p.x)+p.y*p.y*0.58;
		float slit = smoothstep(0.112,0.146,split+0.027*flicker+0.04*heat);
		float inner = 1.0-smoothstep(0.13,0.36,split);
		float edge = smoothstep(1.12,1.32,sun+0.05*soot);
		float iris = lid*slit*(0.63+0.78*flicker+0.62*heat);
		glow = fire*(edge*(0.68+0.69*flicker)+0.63*exp(-abs(scar-radius)*11.0));
		glow += iris*mix(fire,vec3(1.,0.92,0.48),inner);
		glow += fire*(0.38+heat)*exp(-17.0*abs(sun-1.11))*cut;
		tint *= 0.18;
	} else if (spark) {
		glow = vec3(2.4,1.24,0.31)*(0.71+0.28*sin(pulse.w*54.0+stone.z*3.0));
	}
	ALBEDO = tint;
	METALLIC = pupil ? 0.0 : 0.44+0.39*gilt;
	ROUGHNESS = pupil ? 0.98 : 0.19+0.31*cut;
	EMISSION = glow + pulse.z*vec3(0.64,0.37,0.24)*(0.57+rim);
}
"""

class Arm:
	var upper: MeshInstance3D
	var lower: MeshInstance3D
	var hand: MeshInstance3D
	var bolt: MeshInstance3D

var _materials: Array[ShaderMaterial] = []
var _torso: MeshInstance3D
var _sun: MeshInstance3D
var _crown: MeshInstance3D
var _orbit: MeshInstance3D
var _fans: Array[MeshInstance3D] = []
var _arms: Array[Arm] = []
var _flash := OmniLight3D.new()

func _part(mesh: ArrayMesh, skin: ShaderMaterial = null) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	if skin:
		part.material_override = skin
	add_child(part)
	return part

func _finish(mode: StringName) -> ShaderMaterial:
	var skin: ShaderMaterial = _materials[0].duplicate()
	skin.set_shader_parameter(mode,true)
	_materials.append(skin)
	return skin

func _init() -> void:
	var f := TISSUE.new()
	var grain: Texture2D = f.material.get_shader_parameter("grain")
	f.material.shader = Shader.new()
	f.material.shader.code = OBSIDIAN
	f.material.set_shader_parameter("grain",grain)
	_materials.append(f.material)
	_torso = _part(_mantle(f),_finish("shroud"))
	f.grow([Vector4(0,0,-1.05,0.14),Vector4(0,0,-0.86,0.86),Vector4(0,0,-0.56,1.19),Vector4(0,0,-0.15,1.36),Vector4(0,0,0.27,1.33),Vector4(0,0,0.59,1.12),Vector4(0,0,0.8,0.76),Vector4(0,0,0.91,0.32),Vector4(0,0,0.94,0.008)],NIGHT,NIGHT,1.0,76)
	_sun = _part(f.finish(),_finish("pupil"))
	_crown = _part(_corona(f))
	_orbit = _part(_astrolabe(f))
	var plumage := _finish("feathers")
	var lightning := _finish("spark")
	var beam := _bolt(f)
	var humerus := _bone(f,false)
	var ulna := _bone(f,true)
	for s: int in [-1,1]:
		var pinions := _wing(f,s)
		var claw := _hand(f,s)
		for i in 3:
			var fan := _part(pinions,plumage)
			fan.extra_cull_margin = 0.9
			_fans.append(fan)
			var arm := Arm.new()
			arm.upper = _part(humerus)
			arm.lower = _part(ulna)
			arm.hand = _part(claw)
			if i == 0:
				arm.bolt = _part(beam,lightning)
				arm.bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				arm.bolt.extra_cull_margin = 0.5
			_arms.append(arm)
	_flash.light_color = GOLD
	_flash.omni_range = 7.5
	_flash.position = HEAD+Vector3(0,-0.71,0.97)
	add_child(_flash)
	pose(0.0,0.0,0.0,Vector3.ZERO,false,0.0)

func _mantle(f: TISSUE) -> ArrayMesh:
	f.grow([Vector4(0,-2.62,-0.53,0.22),Vector4(0,-1.83,-0.36,1.06),Vector4(0,-1.24,-0.23,1.21),Vector4(0,-0.76,0,1.03),Vector4(0,0.22,0.16,1.84),Vector4(0,0.93,0.19,2.41),Vector4(0,1.53,0.06,2.08),Vector4(0,1.83,0.38,1.41),Vector4(0,1.53,1.88,0.91)],NIGHT,SHALE,0.76,29)
	for i in 34:
		var a := TAU*i/34.0
		var x := sin(a)
		var z := cos(a)
		var h := 2.45+0.58*sin(i*3.19)+0.1*cos(i*7.0)
		var turn := Basis(Vector3.UP,a)
		f.grow([Vector4(0,0.49,1.24,0.39),Vector4(0,-0.38,1.16,0.36),Vector4(0.28,-1.31,1.35,0.41),Vector4(0.07,-1.81,1.64,0.29),Vector4(-0.15,-h,2.02+0.42*x,0.08),Vector4(-0.37,-h-0.29,2.34+0.61*x,0.003)],SHALE,NIGHT,0.48,7,0,turn)
		if i%3 == 0:
			f.grow([Vector4(0,0.31,1.23,0.064),Vector4(0,-0.53,1.28,0.08),Vector4(0.27,-1.31,1.54,0.05),Vector4(0,-1.9,1.86,0.039),Vector4(-0.17,-h,2.1+0.42*x,0.006)],BRASS,GOLD,0.79,6,0.36,turn)
		if z < 0.61:
			f.grow([Vector4(0,0.27,1.53,0.3),Vector4(0,1.03,1.98,0.48),Vector4(0,1.73,2.21,0.42),Vector4(0,2.38+0.28*x,2.33,0.28),Vector4(0,3.03+0.52*cos(7*a),2.71,0.009)],NIGHT,STEEL,0.41,7,0,turn)
	for s: int in [-1,1]:
		for i in 8:
			var t := i/7.0
			var y := -1.32+2.25*t
			var x := s*(1.21+t*1.13)
			var z := 1.25+t*0.68
			f.grow([Vector4(x*0.51,y+0.51,-0.23,0.2),Vector4(x,y+0.37,0.58,0.23),Vector4(x*0.83,y+0.11,z*0.78,0.18),Vector4(x*0.44,y-0.16,z,0.14),Vector4(s*0.13,y-0.06,z-0.14,0.007)],SHALE,ASH,0.72,10)
			f.grow([Vector4(x*0.77,y+0.04,z*0.72,0.036),Vector4(x*0.46,y-0.15,z+0.037,0.052),Vector4(s*0.23,y-0.11,z-0.1,0.009)],BRASS,FLAME,0.77,7,0.83)
		f.grow([Vector4(s*0.37,0.46,1.17,0.2),Vector4(s*0.23,-0.41,1.66,0.17),Vector4(s*0.1,-1.31,1.55,0.09),Vector4(0,-2.51,2.19,0.004)],BRASS,GOLD,0.86,7,0.33)
	return f.finish()

func _ring(f: TISSUE, radius: float, z: float, width: float, tone: Color, glow: float) -> void:
	var band: Array[Vector4] = []
	for i in 97:
		var a := TAU*i/96.0
		band.append(Vector4(sin(a)*radius,cos(a)*radius,z,width))
	f.grow(band,tone,tone,0.92,8,glow)

func _corona(f: TISSUE) -> ArrayMesh:
	_ring(f,1.56,0,0.16,BRASS,0.19)
	_ring(f,1.46,0.13,0.054,WHITE,0.89)
	_ring(f,1.71,0.064,0.033,GOLD,1.22)
	for i in 48:
		var turn := Basis(Vector3.BACK,TAU*i/48.0)
		var h := 1.99+0.24*(i%2)+0.66*float(i%6 == 0)
		f.grow([Vector4(0,1.42,0.12,0.039),Vector4(0,1.61,0.16,0.096),Vector4(0.059,1.81,0.08,0.066),Vector4(0.15,h,0.01,0.003)],FLAME,GOLD,0.68,6,0.64,turn)
		if i%6 == 0:
			for s: int in [-1,1]:
				f.grow([Vector4(0,1.74,0,0.05),Vector4(s*0.18,2.01,-0.09,0.065),Vector4(0.12,2.54,0,0.009)],BRASS,WHITE,0.63,6,0.84,turn)
	return f.finish()

func _astrolabe(f: TISSUE) -> ArrayMesh:
	_ring(f,2.87,0,0.062,GOLD,0.71)
	_ring(f,3.08,-0.1,0.094,BRASS,0.25)
	_ring(f,3.21,0,0.022,WHITE,1.2)
	for i in 36:
		var turn := Basis(Vector3.BACK,TAU*i/36.0)
		var h := 3.64+0.48*cos(i*2.094)+0.45*float(i%9 == 0)
		f.grow([Vector4(0,2.71,0,0.008),Vector4(0,3.02,0.12,0.17),Vector4(0,3.23,0.06,0.11),Vector4(0,h,-0.13,0.004)],NIGHT,GOLD,0.6,6,0.47,turn)
		f.grow([Vector4(0,2.85,0.13,0.018),Vector4(0,3.06,0.23,0.062),Vector4(0,3.19,0.16,0.008)],FLAME,WHITE,0.7,6,1.2,turn)
	return f.finish()

func _wing(f: TISSUE, s: int) -> ArrayMesh:
	f.grow([Vector4(0,0,0,0.41),Vector4(s*0.51,1.01,0,0.58),Vector4(s*1.03,1.65,0,0.54),Vector4(s*1.44,2.46,0.02,0.29),Vector4(s*1.41,3.86,0.37,0.004)],NIGHT,STEEL,0.73,11)
	for row in 3:
		var count := 15+row*3
		for i in count:
			var t := i/float(count-1)
			var turn := Basis(Vector3.BACK,-s*(0.12+1.38*t+row*0.034))
			var length := 5.26+1.29*sin(3.31*t)-row*1.52+0.29*cos(i*4.8+row)+0.42*(i%2)
			var z := row*0.41-0.14*t+0.09*sin(3.41*i)
			var w := 0.41-0.072*row
			var root := 1.31-0.59*row
			var hook := s*(0.16+0.66*(1.0-t))
			var tip := STEEL if (i+row)%5 == 0 else SHALE
			f.grow([Vector4(0,root,z,0.06),Vector4(0,root+0.71,z,w),Vector4(0.09*s,length*0.61,z+0.04,w*1.14),Vector4(hook*0.44,length*0.82,z-0.06,w*0.76),Vector4(hook,length,z-0.39,0.003)],NIGHT,tip,0.33,7,0,turn)
			f.grow([Vector4(0,root,z,0.027),Vector4(0,root+0.71,z+0.13,w*0.17),Vector4(0.09*s,length*0.61,z+0.19,w*0.11),Vector4(hook*0.44,length*0.82,z+0.023,0.027),Vector4(hook,length,z-0.39,0.003)],SHALE,GOLD if i%4 == 0 else STEEL,0.77,5,0.37 if i%4 == 0 else 0.0,turn)
			if row == 0:
				for barb in 3:
					var y := length*(0.57+0.09*barb)
					f.grow([Vector4(s*0.08,y,z,0.041),Vector4(s*0.33,y+0.31,z,0.112),Vector4(s*0.7,y+1.11,z-0.17,0.003)],NIGHT,STEEL,0.43,5,0,turn)
	return f.finish()

func _bone(f: TISSUE, wrist: bool) -> ArrayMesh:
	var w := 0.23 if wrist else 0.34
	f.grow([Vector4(0,0,-0.12,0.012),Vector4(0,0,0,w*1.26),Vector4(0,0.05,0.21,w*1.15),Vector4(0,-0.034,0.56,w*0.73),Vector4(0,0,0.89,w*0.6),Vector4(0,0,1.0,w*0.81),Vector4(0,0,1.07,0.009)],SHALE,ASH,0.87,11)
	for s: int in [-1,1]:
		f.grow([Vector4(s*w*0.4,0,0,0.07),Vector4(s*w,0.1,0.28,0.099),Vector4(s*w*0.61,0.08,0.76,0.063),Vector4(0,0,1,0.015)],NIGHT,BRASS,0.7,7)
		f.grow([Vector4(0,0,0,0.14),Vector4(s*0.19,0.04,0.08,0.16),Vector4(s*0.53,0.21,-0.29,0.005)],NIGHT,STEEL,0.6,7)
	if wrist:
		for i in 3:
			_ring(f,0.186,0.74+0.079*i,0.038,GOLD,0.72)
	return f.finish()

func _hand(f: TISSUE, s: int) -> ArrayMesh:
	f.grow([Vector4(0,0,-0.08,0.14),Vector4(0,0,0.22,0.29),Vector4(s*0.04,0.03,0.49,0.36),Vector4(s*0.06,0,0.65,0.19),Vector4(0,0,0.67,0.003)],SHALE,ASH,0.48,10)
	for i in 5:
		var x := s*(i-1.8)*0.139
		var base := 0.28 if i == 0 else 0.52
		var reach := 0.95+0.45*sin(i*0.77)
		var spread := x*(2.5 if i == 0 else 1.97)
		f.grow([Vector4(x,0,base-0.19,0.064),Vector4(x,0.051,base,0.101),Vector4(x*1.48,0.06,reach-0.34,0.07),Vector4(spread,-0.14,reach-0.17,0.081),Vector4(spread,-0.23,reach,0.048)],ASH,STEEL,0.86,7)
		f.grow([Vector4(spread,-0.17,reach-0.08,0.069),Vector4(spread,-0.25,reach+0.07,0.073),Vector4(spread*0.89,-0.54,reach+0.26,0.006)],BRASS,GOLD,0.63,7,0.61)
	return f.finish()

func _bolt(f: TISSUE) -> ArrayMesh:
	var path: Array[Vector4] = []
	for i in 33:
		var t := i/32.0
		var x := (sin(i*1.39)+0.39*cos(i*3.07))*1.78*t*(1.0-t)
		var y := cos(i*2.14)*t*(1.0-t)
		path.append(Vector4(x,y,t,0.075-0.056*t))
		if i%5 == 1:
			var d := 1 if i%2 else -1
			f.grow([Vector4(x,y,t,0.042),Vector4(x+0.38*d,y+0.12,t+0.035,0.03),Vector4(x+0.31*d,y-0.13,t+0.06,0.02),Vector4(x+1.03*d,y,t+0.11,0.003)],GOLD,WHITE,1.0,5)
	f.grow(path,WHITE,GOLD,1.0,7)
	return f.finish()

func _span(part: MeshInstance3D, start: Vector3, end: Vector3, width: float) -> void:
	var axis := end-start
	var up := Vector3.BACK if absf(axis.normalized().y) > 0.94 else Vector3.UP
	var x := up.cross(axis).normalized()
	var y := axis.cross(x).normalized()
	part.transform = Transform3D(Basis(x*width,y*width,axis),start)

func _gesture(i: int, age: float, gather: float, strike: float, target: Vector3, fury: float) -> void:
	var arm := _arms[i]
	var s := -1 if i < 3 else 1
	var row := i%3
	var wave := 2.1*age+row*2.57+s*0.44
	var flex := sin(wave)+fury*0.32*sin(age*7.1+i)
	var shoulder := _torso.transform*Vector3(s*(1.81-0.32*row),1.04-0.71*row,0.44)
	var elbow := Vector3(s*(3.43-0.34*row+0.17*flex),4.09-1.44*row+0.19*cos(wave),0.69+0.35*flex)
	var wrist := Vector3(s*(3.3+0.29*flex),5.58-2.31*row+0.38*cos(wave),1.94+0.34*flex)
	var palm := Vector3(s*0.29,0.93-row*0.65,0.52)
	if row == 0:
		wrist += Vector3(-s*0.64,1.39,-0.49)*gather+Vector3(-s*0.51,-2.01,1.14)*strike
		elbow += Vector3(s*0.42,0.76,0)*gather
		palm = palm.lerp((target-wrist).normalized(),strike)
	elif row == 1:
		wrist += Vector3(s*1.33,0.4+1.1*gather,0.12+strike)
		palm = Vector3(s*0.88,0.29*flex,0.55)
	else:
		wrist += Vector3(-s*1.17,0.44+0.72*gather,0.65)
		palm = Vector3(-s*0.51,-0.37+0.32*flex,0.84)
	var size := 1.17-row*0.14
	_span(arm.upper,shoulder,elbow,size)
	_span(arm.lower,elbow,wrist,size)
	_span(arm.hand,wrist,wrist+palm.normalized()*size,size)
	arm.hand.rotate_object_local(Vector3.BACK,s*(1.19+0.37*flex+0.51*gather))
	if arm.bolt:
		arm.bolt.visible = gather > 0.17 or strike > 0.01
		if arm.bolt.visible:
			var knuckle := arm.hand.transform*Vector3(0,0,0.93)
			var summit := knuckle+Vector3(-s*1.73,7.0,0.61)
			var floor_hit := target+Vector3(s*0.36,0,0)
			var tip := summit.lerp(floor_hit,smoothstep(0.0,1.0,strike))
			_span(arm.bolt,knuckle,tip,0.36+0.73*gather+0.81*strike)

func pose(age: float, windup: float, strike: float, target: Vector3, frenzy: bool, hit: float, _ground = null) -> void:
	var fury := 1.0 if frenzy else 0.0
	var gather := windup*(1.0-strike)
	var charge := maxf(windup,strike)
	var pulse := Vector4(charge,fury,hit,age)
	for skin in _materials:
		skin.set_shader_parameter("pulse",pulse)
	var breath := sin(2.05*age)
	_torso.position = BODY+Vector3(0.083*cos(age),0.17*breath+0.32*gather-0.22*strike,-0.19*hit)
	_torso.rotation = Vector3(0.11*strike-0.068*gather,0.065*sin(age*1.41),0.042*cos(age*1.86))
	_sun.position = HEAD
	_sun.rotation = Vector3(0.3-0.09*gather+0.12*strike,0.098*sin(1.56*age),0.12*cos(1.73*age)+0.27*hit)
	_crown.position = HEAD-_sun.basis.z*0.41
	_crown.rotation = Vector3(0.3,0.08*cos(1.54*age),age*0.33+gather*0.62)
	_orbit.position = Vector3(0,5.51+0.19*breath+gather*0.43,-0.71)
	_orbit.rotation = Vector3(0.21+0.24*cos(age*0.97),0.28*sin(age*1.73),-age*0.17-gather*0.71)
	_flash.light_energy = 0.56+charge*(2.1+0.82*cos(age*31.7))+0.59*fury
	for i in _fans.size():
		var s := -1 if i < 3 else 1
		var row := i%3
		var beat := sin(age*2.23-row*0.68+s*0.14)
		var fan := _fans[i]
		fan.position = _torso.transform*Vector3(s*(1.04+0.24*row),1.1-row*0.56,-1.05+0.54*row)
		fan.rotation = Vector3(0.072+0.078*beat,s*(0.32+0.27*beat+0.23*gather-0.62*strike),s*(0.13-0.67*row+(0.087+0.084*fury)*beat+0.21*gather-0.16*strike))
		fan.scale = Vector3.ONE*(0.94-0.139*row)
		_gesture(i,age,gather,strike,target,fury)
