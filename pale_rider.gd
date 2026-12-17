extends Node3D

const Shell = preload("res://boss_shell.gd")
const HIDE := 0x221b32
const VOID := 0x08061a
const IRON := 0x404967
const BONE := 0xd7cbb0
const GOLD := 0xe9a64d
const FIRE := 0x55ffe5
const PALE := 0xfff9cd
const GRIP := Vector3(-1.22,5.54,1.08)
const CLOTH := 0.25
const FLAME := 0.5
const LIGHT := 0.75

var _skin := ShaderMaterial.new()
var _horse: MeshInstance3D
var _skull: MeshInstance3D
var _jaw: MeshInstance3D
var _rider: MeshInstance3D
var _sabre: MeshInstance3D
var _upper: MeshInstance3D
var _lower: MeshInstance3D
var _legs: Array[MeshInstance3D] = []

func _init() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform vec3 pulse;
varying vec3 local;
void vertex() {
	local = VERTEX;
	float wave = 2.8 * local.x + 3.2 * local.z + 1.7 * local.y;
	if (COLOR.a > 0.15 && COLOR.a < 0.36) {
		float gust = wave - age * 5.2;
		VERTEX.yz += vec2(0.39 * sin(gust), 0.62 * cos(gust * 0.8)) * UV.y;
	} else if (COLOR.a > 0.4 && COLOR.a < 0.6) {
		VERTEX.xy += vec2(0.22 * sin(wave - age * 8.3), 0.29 * cos(wave - age * 13.0) + pulse.x * 0.5) * UV.y;
	}
}
void fragment() {
	vec2 uv = local.xy + local.z * vec2(0.52, -0.75);
	float stain = texture(grain, uv * 0.24).r;
	float grit = texture(grain, uv * 2.36 + stain * 0.21).r;
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5);
	vec3 fire = mix(vec3(0.035, 0.89, 0.8), vec3(0.59, 0.16, 1.0), 0.73 * pulse.y);
	vec3 tint = COLOR.rgb * (0.32 + stain * 0.73 + grit * 0.52);
	float metal = step(0.88, COLOR.a);
	ALBEDO = tint;
	ROUGHNESS = 0.52 + grit * 0.24 - metal * 0.35;
	METALLIC = metal * 0.69;
	vec3 aura = (0.17 + 0.21 * metal) * tint + rim * (0.16 + 0.27 * stain + 0.29 * pulse.x) * fire;
	if (COLOR.a > 0.15 && COLOR.a < 0.36) {
		float rot = UV.y * UV.y + 0.75 * stain + 0.27 * grit;
		if (rot > 1.58) { discard; }
		aura += fire * smoothstep(1.32, 1.58, rot);
	} else if (COLOR.a > 0.4 && COLOR.a < 0.6) {
		float wisp = texture(grain, uv * vec2(1.4, 0.42) - vec2(0.0, age * 1.58)).r;
		float heat = 1.4 * wisp - UV.y * UV.y;
		if (heat < -0.15) { discard; }
		aura = (0.44 + pulse.x + heat) * fire + vec3(0.87, 0.99, 1.0) * smoothstep(0.68, 1.08, heat);
	} else if (COLOR.a > 0.65 && COLOR.a < 0.85) {
		aura = (1.4 + pulse.x) * fire + COLOR.rgb * (1.3 - rim);
	}
	EMISSION = aura + pulse.z * vec3(0.97, 0.48, 0.28) * (0.42 + grit);
}
"""
	_skin.shader = shader
	_horse = _mount()
	_skin.set_shader_parameter("grain",_horse.mesh.surface_get_material(0).get_shader_parameter("grain"))
	_face()
	_knight()
	_weapon()
	var thigh := _limb(true)
	var shank := _limb(false)
	for i in 4:
		_legs.append(_part(self,thigh))
		_legs.append(_part(self,shank))
	pose(0.0,0.0,0.0,Vector3.ZERO,false,0.0)

func _part(host: Node3D, mesh: ArrayMesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _skin
	host.add_child(part)
	return part

func _finish(shape: SurfaceTool) -> ArrayMesh:
	shape.generate_normals()
	return shape.commit()

func _mount() -> MeshInstance3D:
	var p := Shell.new()
	p.profile(Vector3(0,0,-3.22),Vector3.BACK,PackedVector2Array([
		Vector2(0,0),Vector2(0.42,0.87),Vector2(1.05,1.21),Vector2(1.9,1.04),Vector2(2.6,1.13),
		Vector2(3.54,1.38),Vector2(4.09,1.28),Vector2(4.79,0.91),Vector2(5.15,0)
	]),HIDE,0.0,26)
	p.curve(Vector3(0,0,0.66),Vector3(0,0.88,1.01),Vector3(0,1.16,2.14),1.01,HIDE,0.68)
	for s: int in [-1,1]:
		for i in 6:
			var edge := Vector3(s*(1.34-0.066*i),0.38-i*0.14,0.77-0.27*i)
			p.curve(Vector3(0,-0.36-i*0.14,1.87-0.11*i),edge+Vector3(0,-0.44,0.72),edge,0.14,BONE if i else GOLD,0.04,1.0)
			p.curve(Vector3(0,-0.40-i*0.14,1.85-0.11*i),edge+Vector3(0,-0.56,0.66),edge,0.045,FIRE,0.01,LIGHT)
		for i in 12:
			var root := Vector3(s*0.43,1.31-0.08*i,1.81-0.13*i)
			var tip := root + Vector3(s*(0.62+0.38*sin(2.1*i)),0.93+0.48*cos(4.7*i),-1.42)
			p.curve(root,root+Vector3(s*0.63,0.79,-0.36),tip,0.27,IRON,0.0,FLAME)
		for i in 7:
			var tip := Vector3(s*(0.27+0.53*sin(i*1.86)),0.24+0.85*sin(i*3.78),-6.02-0.21*i)
			p.curve(Vector3(0,0.46,-2.62),Vector3(s*0.51,1.08,-4.21),tip,0.23,HIDE,0.0,FLAME)
	return _part(self,_finish(p))

func _face() -> void:
	var p := Shell.new()
	p.profile(Vector3(0,0.77,-0.52),Vector3(0,-1.37,1.64),PackedVector2Array([
		Vector2(0,0),Vector2(0.18,0.73),Vector2(0.34,0.82),Vector2(0.55,0.56),
		Vector2(0.76,0.43),Vector2(0.89,0.52),Vector2(0.98,0.47),Vector2(1.06,0)
	]),BONE,0.0,24)
	p.curve(Vector3(0,0.98,0.25),Vector3(0,0.55,0.86),Vector3(0,-0.37,1.4),0.132,GOLD,0.034,1.0)
	var jaw := Shell.new()
	jaw.curve(Vector3(0,-0.24,-0.03),Vector3(0,-0.78,0.53),Vector3(0,-1.03,1.02),0.36,VOID,0.29)
	for s: int in [-1,1]:
		var ear := Vector3(s*0.51,0.73,-0.16)
		p.curve(ear,Vector3(s*0.76,1.2,-0.19),Vector3(s*0.84,1.67,-0.33),0.23,IRON)
		p.curve(ear,Vector3(s*0.75,1.21,0.0),Vector3(s*0.84,1.64,-0.31),0.12,GOLD,0.0,1.0)
		var eye := Vector3(s*0.54,0.44,0.58)
		p.curve(eye-Vector3.BACK*0.34,eye,eye+Vector3(0,0,0.113),0.337,VOID,0.223)
		p.curve(eye+Vector3(-s*0.19,-0.04,0.12),eye+Vector3(0,0.02,0.165),eye+Vector3(s*0.29,0.14,0.035),0.083,FIRE,0.114,LIGHT)
		p.curve(eye+Vector3(-s*0.29,0.08,0.14),eye+Vector3(s*0.19,0.28,0.0),Vector3(s*1.19,1.01,-0.51),0.124,GOLD,0.0,1.0)
		for i in 6:
			p.curve(eye,eye+Vector3(s*0.46,0.26,0.01),eye+Vector3(s*(0.82+0.12*i),0.61+0.31*sin(i*7.9),-0.73-i*0.24),0.104,IRON,0.0,FLAME)
		var nose := Vector3(s*0.27,-0.45,1.36)
		p.curve(nose+Vector3(s*0.076,0.13,-0.11),nose,nose+Vector3(-s*0.085,-0.18,0.023),0.124,VOID,0.073)
		var bit := Vector3(s*0.47,-0.69,0.94)
		p.curve(ear,Vector3(s*0.77,-0.036,0.47),bit,0.082,GOLD,0.075,1.0)
		p.curve(bit,Vector3(s*1.66,-0.63,0.17),GRIP-Vector3(0,4.35,2.4),0.046,GOLD,0.04,1.0)
		jaw.curve(Vector3(s*0.48,0.01,-0.11),Vector3(s*0.44,-0.88,0.46),Vector3(s*0.12,-1.18,1.04),0.23,BONE,0.165)
		for i in 6:
			var x := s*(0.069+i*0.068)
			var root := Vector3(x,-0.78+0.029*i,1.235-0.022*i*i)
			p.curve(root,root+Vector3(0,-0.18,0.046),root+Vector3(0,-0.48 if i == 4 else -0.28,-0.08),0.087,BONE,0.018)
			root.y -= 0.38
			root.z -= 0.14
			jaw.curve(root,root+Vector3(0,0.144,0.024),root+Vector3(0,0.24,0),0.076,BONE,0.014)
	_skull = _part(self,_finish(p))
	_jaw = _part(_skull,_finish(jaw))

func _knight() -> void:
	var p := Shell.new()
	p.profile(Vector3(0,-0.34,-0.24),Vector3(0,1,0.22),PackedVector2Array([
		Vector2(0,0.72),Vector2(0.87,0.59),Vector2(1.17,0.76),Vector2(2.06,1.08),
		Vector2(2.44,1.04),Vector2(2.8,0.54),Vector2(3.01,0.48)
	]),IRON,1.0,18)
	p.profile(Vector3(0,2.44,0.43),Vector3.UP,PackedVector2Array([
		Vector2(0,0.27),Vector2(0.41,0.567),Vector2(0.91,0.73),Vector2(1.02,0.78),
		Vector2(1.39,0.64),Vector2(1.61,0.41),Vector2(2.0,0)
	]),IRON,1.0,16)
	p.curve(Vector3(0,4.32,0.47),Vector3(0,3.54,1.185),Vector3(0,2.63,1.06),0.134,GOLD,0.031,1.0)
	for s: int in [-1,1]:
		p.curve(Vector3(s*0.05,3.19,1.16),Vector3(s*0.39,3.27,1.052),Vector3(s*0.68,3.34,0.72),0.19,VOID,0.103)
		p.curve(Vector3(s*0.11,3.19,1.34),Vector3(s*0.32,3.26,1.255),Vector3(s*0.59,3.32,1.02),0.039,PALE,0.066,LIGHT)
		for i in 4:
			var crest := Vector3(s*0.63,3.43,0.86-0.29*i)
			p.curve(crest,crest+Vector3(s*(0.24+0.21*i),0.47,-0.1),crest+Vector3(s*(0.172+0.39*i),1.64-0.27*i,-0.48),0.187,GOLD,0.0,1.0)
			var rib := Vector3(s*(0.94-0.07*i),2.19-0.32*i,0.42)
			p.curve(rib,rib+Vector3(-s*0.38,-0.14,0.61),Vector3(0,1.63-0.27*i,1.19-i*0.16),0.143,GOLD,0.031,1.0)
			p.curve(Vector3(0.79*s,2.04-i*0.12,0.24),Vector3(1.34*s,2.35-i*0.17,0.16),Vector3((1.84+i*0.14)*s,2.96-i*0.34,-0.17),0.445,IRON if i%2 else GOLD,0.0,1.0)
		var knee := Vector3(s*1.43,-0.66,0.89)
		p.curve(Vector3(s*0.26,0.13,0),Vector3(s*1.16,-0.12,0.31),knee,0.51,IRON,0.39,1.0)
		p.curve(knee,Vector3(s*1.52,-1.47,0.39),Vector3(s*1.44,-2.09,0.68),0.409,IRON,0.226,1.0)
		p.curve(knee,Vector3(s*1.59,-0.54,1.17),knee+Vector3(s*0.24,0.51,0.54),0.317,GOLD,0.0,1.0)
	var elbow := Vector3(-1.73,1.16,0.33)
	p.curve(Vector3(-1.14,2.16,0.33),Vector3(-1.41,1.78,0.12),elbow,0.41,IRON,0.252,1.0)
	p.curve(elbow,Vector3(-1.59,1.09,0.98),GRIP-Vector3(0,4.29,-0.27),0.33,GOLD,0.218,1.0)
	_rider = _part(self,_finish(p))
	_cape()

func _cape() -> void:
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROW := 81
	for j in 17:
		var v := j/16.0
		for i in ROW:
			var u := i/40.0-1.0
			var hem := 0.79+0.16*sin(i*1.35)+0.17*cos(i*3.81)
			var length := v*lerpf(1.0,hem,pow(v,5.0))
			var fold := cos(25.0*u+length*2.35)
			var x := u*(1.41+length*4.29)-length*2.53
			var y := 2.24-length*(4.48-2.37*u*u+1.92*u)+0.25*fold
			var z := -0.22-4.39*length+0.37*fold+0.16*sin(47*u)
			var hue := Color("321832").lerp(Color("994168"),0.52+0.43*fold)
			hue.a = CLOTH
			cloth.set_color(hue)
			cloth.set_uv(Vector2(u,v))
			cloth.add_vertex(Vector3(x,y,z))
			if j and i and not (v > 0.56 and i%9 == 0):
				var k := j*ROW+i
				cloth.add_index(k-ROW-1)
				cloth.add_index(k-ROW)
				cloth.add_index(k)
				cloth.add_index(k)
				cloth.add_index(k-1)
				cloth.add_index(k-ROW-1)
	_part(_rider,_finish(cloth))

func _weapon() -> void:
	var p := Shell.new()
	p.profile(Vector3.ZERO,Vector3.UP,PackedVector2Array([
		Vector2(-1,0),Vector2(-0.74,0.21),Vector2(-0.6,0.12),Vector2(0.43,0.12),Vector2(0.57,0.25),Vector2(0.72,0.16)
	]),GOLD,1.0,10)
	for i in 4:
		p.curve(Vector3(-0.26,-0.17+0.12*i,-0.1),Vector3(-0.08,-0.17+0.12*i,0.18),Vector3(0.19,-0.17+0.12*i,0.05),0.116,IRON,0.079,1.0)
	for s: int in [-1,1]:
		p.curve(Vector3(0,0.52,0),Vector3(0.71*s,0.73,0),Vector3(1.04*s,1.21,0),0.189,GOLD,0.0,1.0)
	_sabre = _part(self,_finish(p))
	p = Shell.new()
	p.profile(Vector3(0,0.47,0),Vector3(-0.21,1,0),PackedVector2Array([
		Vector2(0,0.117),Vector2(0.34,0.43),Vector2(0.82,0.24),Vector2(2.47,0.31),
		Vector2(3.09,0.49),Vector2(3.36,0.44),Vector2(4.49,0)
	]),IRON,1.0,8,Vector3(0.96,0,0))
	p.curve(Vector3(-0.14,0.68,0),Vector3(0.18,2.59,0),Vector3(-0.94,4.96,0),0.18,PALE,0.01,LIGHT)
	p.curve(Vector3(0.23,0.68,0),Vector3(0.65,2.51,0),Vector3(-0.94,4.96,0),0.092,GOLD,0.0,1.0)
	_part(_sabre,_finish(p)).scale.z = 0.32
	p = Shell.new()
	p.curve(Vector3.ZERO,Vector3(0,0,0.47),Vector3.BACK,0.42,IRON,0.26,1.0)
	_upper = _part(self,_finish(p))
	p = Shell.new()
	p.curve(Vector3.ZERO,Vector3(0,0,0.51),Vector3.BACK,0.32,GOLD,0.19,1.0)
	_lower = _part(self,_finish(p))

func _limb(thigh: bool) -> ArrayMesh:
	var p := Shell.new()
	if thigh:
		p.profile(Vector3.ZERO,Vector3.BACK,PackedVector2Array([
			Vector2(-0.36,0),Vector2(-0.18,0.55),Vector2(0.21,0.69),Vector2(0.53,0.54),
			Vector2(0.86,0.29),Vector2(1.05,0.278),Vector2(1.13,0)
		]),HIDE,0.0,16)
	else:
		p.profile(Vector3.ZERO,Vector3.BACK,PackedVector2Array([
			Vector2(-0.13,0),Vector2(0.01,0.31),Vector2(0.2,0.19),Vector2(0.52,0.16),
			Vector2(0.64,0.22),Vector2(0.8,0.18)
		]),BONE,0.0,14)
		p.profile(Vector3.ZERO,Vector3.BACK,PackedVector2Array([
			Vector2(0.69,0.18),Vector2(0.78,0.29),Vector2(0.93,0.37),Vector2(1,0.38),Vector2(1,0)
		]),IRON,1.0,12)
	for i in 3:
		var z := 0.92-0.089*i
		var r := (0.35+0.09*i) if thigh else (0.39-0.052*i)
		p.profile(Vector3.BACK*z,Vector3.BACK,PackedVector2Array([Vector2(-0.045,r*0.72),Vector2(0,r),Vector2(0.045,r*0.72)]),GOLD if i != 1 else FIRE,1.0 if i != 1 else LIGHT,12)
	return _finish(p)

func _span(part: Node3D, a: Vector3, b: Vector3) -> void:
	var axis := b-a
	var up := axis.cross(Vector3.RIGHT).normalized()
	part.transform = Transform3D(Basis(up.cross(axis).normalized(),up,axis),a)

func _stride(i: int, age: float, rear: float, strike: float, ground) -> void:
	var s := -1 if i%2 == 0 else 1
	var beat := age*4.64+s*1.55
	var hip: Vector3
	var knee: Vector3
	var hoof: Vector3
	if i < 2:
		hip = _horse.transform*Vector3(s*0.92,0.09,0.67)
		knee = Vector3(s*1.78,2.31+0.37*sin(beat)+0.91*rear,2.21+0.32*cos(beat))
		hoof = Vector3(s*1.65,0.97+0.31*sin(beat+0.7)+1.15*rear,1.48+0.6*cos(beat))
		knee += Vector3(0,-0.41,0.51)*strike
		hoof = hoof.lerp(Vector3(s*1.85,0.01,3.34),strike)
	else:
		hip = _horse.transform*Vector3(s*0.82,0,-1.94)
		knee = Vector3(s*1.15,1.43+0.13*sin(beat),-2.49+0.23*cos(beat))
		hoof = Vector3(s*1.27,0.0,-1.85+s*0.38)
	if ground:
		var point := to_global(hoof)
		point.y = ground.height_at(point)
		hoof.y += to_local(point).y
	_span(_legs[i*2],hip,knee)
	_span(_legs[i*2+1],knee,hoof)

func pose(age: float, windup: float, strike: float, target: Vector3, frenzy: bool, hit: float, ground = null) -> void:
	var breath := sin(age*3.21)
	var rear := windup*(1.0-strike)
	var aim := clampf(atan2(target.x,maxf(target.z,0.1)),-0.4,0.4)
	_skin.set_shader_parameter("age",age)
	_skin.set_shader_parameter("pulse",Vector3(maxf(windup,strike),1.0 if frenzy else 0.0,hit))
	_horse.position = Vector3(0.08*sin(age*1.84),3.05+0.11*breath+0.29*rear-0.16*strike,0)
	_horse.rotation = Vector3(-0.21-0.16*rear+0.16*strike,0.061*sin(age*2.03),0.048*breath)
	_skull.position = Vector3(0,4.35,2.4)
	_skull.rotation = Vector3(0.09+0.073*breath-0.25*rear+0.19*strike-0.14*hit,aim+0.115*sin(age*1.58),0.07*sin(age*2.14)+0.13*hit)
	_jaw.rotation.x = 0.17+0.078*breath+0.29*rear+0.09*strike
	_rider.position = Vector3(0,4.29+0.09*breath+0.27*rear-0.12*strike,-0.27)
	_rider.rotation = Vector3(0.045*breath-0.098*rear+0.21*strike-0.13*hit,0.09*aim-0.18*rear+0.27*strike,0.044*sin(age*2.24))
	var elbow := _rider.transform*Vector3(1.94,1.13+0.91*rear,0.38+0.67*strike)
	_sabre.position = _rider.transform*Vector3(2.81,1.67+0.94*rear+0.14*breath,1.47-1.03*rear+0.71*strike)
	_sabre.rotation = Vector3(0.15+0.09*breath-0.75*rear+1.85*strike,aim*strike,-0.83+0.47*rear+0.99*strike+0.093*sin(age*1.79))
	_span(_upper,_rider.transform*Vector3(1.16,2.12,0.23),elbow)
	_span(_lower,elbow,_sabre.position)
	for i in 4:
		_stride(i,age,rear,strike,ground)
