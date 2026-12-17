extends Node3D

const Props = preload("res://night_props.gd")
const LAYER := 1 << 18
const BASE_SEGMENTS := 3
const BASE_LINKS := 10

var names := ["Szpony chirurga", "Miecz ubojowy", "Kotwa rzeźnika", "Pistolety ubojowe", "Kauter", "Młot łańcuchowy", "Defibrylator", "Gwoździarka"]
var loading := 0.0
var levels := PackedByteArray()
var _rig: Node3D = preload("res://siege_arms.glb").instantiate()
var halo: MeshInstance3D = _rig.get_node("Flash")
var _left: MeshInstance3D = _rig.get_node("Left")
var _right: MeshInstance3D = _rig.get_node("Right")
var _cuff: MeshInstance3D = _rig.get_node("Sleeve")
var _other_cuff: MeshInstance3D
var _tools: Array[Node3D]
var _offhand: Node3D
var _stock := Node3D.new()
var _segments: MultiMesh
var _chain: MultiMesh
var _fittings: Dictionary[int, MultiMesh] = {}
var _streams: MultiMesh
var _knife: MeshInstance3D
var _slot := -2
var _level := -1
var _drawn := -1.0
var _shot_at := -1.0
var _shot_slot := -1
var _left_shot := true
var _last_time := -1.0
var _aim := Vector3.ZERO
var _lag := Vector2.ZERO

func _init() -> void:
	levels.resize(Props.NOVA)

func _ready() -> void:
	add_child(_rig)
	_rig.scale = Vector3.ONE * 0.00048
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://siege_finish.gdshader")
	finish.set_shader_parameter("patina",preload("res://siege_patina.png"))
	for part: MeshInstance3D in _rig.find_children("*","MeshInstance3D"):
		part.material_override = finish
		part.layers = LAYER
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig.get_node("Bellows/Jet").hide()
	_stock.hide()
	add_child(_stock)
	for path in ["Claws","Sword","Harpoon","Pistol","Bellows","Flail","Coil","Stake"]:
		var tool: MeshInstance3D = _rig.get_node(path)
		tool.hide()
		_tools.append(tool)
		_stock.add_child(tool.duplicate())
	_repeat(_stock.get_node("Sword/Vertebra"),BASE_SEGMENTS,96)
	_repeat(_stock.get_node("Flail/Link"),BASE_LINKS,26,PI/2)
	_segments = _batch(_tools[Props.SWORD],_rig.get_node("Sword/Vertebra").mesh,BASE_SEGMENTS + Props.MAX_LEVEL)
	_chain = _batch(_tools[Props.FLAIL],_rig.get_node("Flail/Link").mesh,BASE_LINKS + Props.MAX_LEVEL)
	_rig.get_node("Sword/Vertebra").free()
	_rig.get_node("Flail/Link").free()
	_streams = _batch(_tools[Props.BELLOWS],_rig.get_node("Bellows/Jet").mesh)
	var fittings := preload("res://siege_fittings.glb").instantiate()
	for pattern in fittings.get_children():
		var socket: MeshInstance3D = _rig.find_child(pattern.name,true,false)
		var tool := socket if socket.get_parent() == _rig else socket.get_parent()
		var row := _batch(socket,pattern.get_child(0).mesh)
		for piece: MeshInstance3D in pattern.get_children():
			row.set_instance_transform(piece.get_index(),piece.transform)
		_fittings[_tools.find(tool)] = row
	fittings.free()
	_offhand = _tools[Props.PISTOLS].duplicate()
	_rig.add_child(_offhand)
	_other_cuff = _cuff.duplicate()
	_rig.add_child(_other_cuff)
	halo.hide()
	var blast := OmniLight3D.new()
	blast.light_color = Color("ffd08f")
	blast.omni_range = 4.8
	blast.light_energy = 1.65
	halo.add_child(blast)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.02,0.025,-0.07)
	fill.light_color = Color("c4e7ff")
	fill.light_cull_mask = LAYER
	fill.omni_range = 0.37
	fill.light_energy = 0.058
	add_child(fill)

func _repeat(first: Node3D, count: int, step: float, twist := 0.0) -> void:
	for i in range(1,count):
		var piece := first.duplicate() as Node3D
		first.get_parent().add_child(piece)
		piece.position.y += step*i
		piece.rotation.y = twist*i

func _batch(socket: MeshInstance3D, mesh: Mesh, count := Props.MAX_LEVEL) -> MultiMesh:
	var row := MultiMesh.new()
	row.transform_format = MultiMesh.TRANSFORM_3D
	row.mesh = mesh
	row.instance_count = count
	row.visible_instance_count = 0
	var part := MultiMeshInstance3D.new()
	part.multimesh = row
	part.layers = LAYER
	part.material_override = socket.material_override
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	socket.add_child(part)
	return row

func _fit(tool: Node3D) -> void:
	_level = levels[_slot]
	if _fittings.has(_slot):
		_fittings[_slot].visible_instance_count = _level
	match _slot:
		Props.CLAWS:
			tool.get_node("Talons").scale = Vector3(1+0.04*_level,1,1+0.112*_level)
		Props.SWORD:
			_segments.visible_instance_count = BASE_SEGMENTS + _level
		Props.HARPOON:
			var barb: Node3D = tool.get_node("Barb")
			barb.scale = Vector3(1+0.078*_level,1+0.032*_level,1)
			barb.position.y = 84 * (1-barb.scale.y)
		Props.FLAIL:
			_chain.visible_instance_count = BASE_LINKS + _level
		Props.STAKE:
			var spike: Node3D = tool.get_node("Spike")
			spike.scale = Vector3(1+0.066*_level,1+0.066*_level,1+0.161*_level)
			spike.position.y = 86 * (1-spike.scale.y)

func pickup(slot: int) -> Node3D:
	var model := _stock.get_child(slot).duplicate() as Node3D
	model.show()
	model.scale = Vector3.ONE * 0.0017
	model.rotation = Vector3(0,-1.34,0.23)
	model.position = Vector3(-0.37,-0.17,0)
	match slot:
		Props.SWORD, Props.FLAIL:
			model.rotation = Vector3(0,0,-0.86)
			model.position = Vector3(-0.31,-0.28,0)
		Props.PISTOLS:
			var twin := model.duplicate() as Node3D
			model.add_child(twin)
			twin.transform = Transform3D(Basis(Vector3.RIGHT,0.18),Vector3(-19,-135,46))
			model.position = Vector3(-0.19,0.02,0)
			model.scale = Vector3.ONE * 0.0028
		Props.CLAWS:
			model.rotation = Vector3(0.39,-1.34,-0.79)
			model.position = Vector3(-0.21,-0.11,0)
			model.scale = Vector3.ONE * 0.0031
		Props.STAKE:
			model.position.x = -0.51
	return model

func shoot(slot: int, phase: float, time: float) -> Vector3:
	_shot_at = time
	_shot_slot = slot
	if slot == Props.PISTOLS:
		_left_shot = not _left_shot
	hold(slot,phase,1,time)
	return halo.global_position

func muzzle_world() -> Vector3:
	if _slot == -1:
		return _knife.to_global(Vector3.UP*260)
	var tool := _tools[_slot]
	match _slot:
		Props.CLAWS:
			return tool.get_node("Talons").to_global(Vector3(-36,0,-194))
		Props.SWORD:
			return tool.get_node("Point").to_global(Vector3.UP*189)
		Props.HARPOON:
			return tool.to_global(Vector3(0,84,-357))
		Props.BELLOWS:
			return tool.get_node("Jet").global_position
		Props.FLAIL:
			return tool.get_node("Thorns").global_position
		Props.COIL:
			return tool.get_node("Discharge").global_position
	return halo.global_position

func _carry(phase: float, time: float) -> void:
	var delta := time - _last_time
	if delta <= 0.0:
		return
	_last_time = time
	var camera := get_parent_node_3d()
	var frame := camera.global_basis if camera else Basis.IDENTITY
	var turn := frame.transposed() * _aim
	_aim = -frame.z
	_lag = (_lag * exp(-delta*14.0) + Vector2(turn.x,turn.y)*0.46).limit_length(0.065)
	var breath := sin(time*1.83)
	rotation = Vector3(_lag.y + breath*0.004,-_lag.x,-_lag.x*0.65 + sin(phase-0.64)*0.009)
	position = Vector3(_lag.x*0.05,_lag.y*0.05 + breath*0.0014,cos(phase*2.0)*0.0012)
	var draw := 1.0 - smoothstep(0.0,0.2,time - _drawn)
	_rig.position = Vector3(sin(phase)*3,sin(phase*2)*2 - draw*74,draw*30) * 0.00048
	_rig.rotation.z = sin(phase)*0.016 + draw*0.16

func _arm(side: int, grip: Vector3, pose: Basis) -> void:
	var hand := _left if side < 0 else _right
	var sleeve := _other_cuff if side < 0 else _cuff
	hand.basis = pose * Basis(Vector3.BACK,side*PI/2)
	hand.position = grip - hand.basis * Vector3(side*65,-9,-11)
	var wrist := hand.transform * Vector3(side*68,-68,29)
	var elbow := Vector3(side*310,-308,-63)
	sleeve.position = (wrist + elbow)*0.5
	sleeve.quaternion = Quaternion(Vector3.UP,wrist.direction_to(elbow))
	sleeve.scale = Vector3(76,wrist.distance_to(elbow) + 53,72)

func hold(slot: int, phase: float, t: float, time: float) -> void:
	if slot == -1 and not _knife:
		_knife = MeshInstance3D.new()
		_knife.mesh = preload("res://trail_flint.gd").new().build()
		_knife.material_override = _right.material_override
		_knife.layers = LAYER
		_knife.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rig.add_child(_knife)
	var tool := _knife if slot == -1 else _tools[slot]
	if slot != _slot:
		if _slot != -2:
			(_knife if _slot == -1 else _tools[_slot]).hide()
			_drawn = time
		_slot = slot
		tool.show()
		_offhand.visible = slot == Props.PISTOLS
		_left.visible = slot not in [-1,Props.CLAWS,Props.SWORD,Props.FLAIL]
		_other_cuff.visible = _left.visible
		if slot >= 0:
			_fit(tool)
	elif slot >= 0 and _level != levels[slot]:
		_fit(tool)
	_carry(phase,time)
	var age := time - _shot_at if slot == _shot_slot else 1.0
	halo.visible = age < 0.048
	var support := Vector3.ZERO
	match slot:
		-1, Props.CLAWS, Props.SWORD:
			_cut(tool,t)
		Props.FLAIL:
			_flail(tool,t,time)
		Props.PISTOLS:
			_pistol(_offhand,-1,age,phase)
			_pistol(tool,1,age,phase)
			return
		Props.STAKE:
			support = _stake(tool,age)
		_:
			var swing := smoothstep(0,0.21,t) - smoothstep(0.28,1,t)
			tool.position = Vector3(142,-178,-321+22*swing)
			tool.rotation = Vector3(0.067+0.055*swing,0.16,-0.06-0.052*swing)
			match slot:
				Props.HARPOON:
					support = Vector3(0,19,-224)
					tool.position += Vector3(2,-2,3*swing)*_level
					tool.rotation.y += 0.075
					tool.rotation.z -= 0.16 + 0.016*_level*swing
					var line := 950*(smoothstep(0.19,0.42,t) - smoothstep(0.48,1,t))
					tool.get_node("Winch").rotation.x = -line/31
					tool.get_node("Barb").position.z = -line
					tool.get_node("Tether").scale.z = 1+line
				Props.BELLOWS:
					support = Vector3(0,19,-250)
					tool.position.x += 24
					if _level:
						tool.position += Vector3(20+3*_level,-20-2*_level,0)
					tool.rotation.z += 0.19 + 0.012*_level*swing
					tool.get_node("Bladder").scale = Vector3(1+0.11*swing,1+0.11*swing,1-0.29*swing)
					tool.get_node("Needle").rotation.z = 0.75 - swing*1.93 + 0.045*sin(time*36)
					var jet: Node3D = tool.get_node("Jet")
					jet.visible = swing > 0.03
					_streams.visible_instance_count = _level if jet.visible else 0
					if jet.visible:
						jet.scale = Vector3.ONE * swing * (1.3+0.23*sin(113*time))
						jet.rotation.z = time*28
						for i in _level:
							var nozzle := _fittings[slot].get_instance_transform(i)
							nozzle.basis = nozzle.basis * Basis(Vector3.RIGHT,0.12) * jet.basis.scaled(Vector3(0.39,0.39,0.76))
							_streams.set_instance_transform(i,nozzle)
				Props.COIL:
					support = Vector3(0,19,-235)
					tool.position += Vector3(2,-2,0)*_level
					tool.rotation.z -= 0.31 + 0.014*_level*swing
					tool.rotation.y += 0.085
					tool.get_node("Rotor").rotation.z = time*2.0 + swing*PI*(1+0.16*_level)
					var arc: Node3D = tool.get_node("Discharge")
					arc.rotation.x = time*112
					arc.scale = Vector3(1,1+5*swing,1+5*swing)
	_arm(1,tool.position,tool.basis)
	if _left.visible:
		_arm(-1,tool.transform * support,tool.basis)

func _cut(tool: Node3D, t: float) -> void:
	var wind := smoothstep(0,0.12,t) - smoothstep(0.12,0.3,t)
	var strike := smoothstep(0.1,0.32,t) - smoothstep(0.32,0.63,t)
	var sweep := smoothstep(0.18,0.57,t) - smoothstep(0.57,0.98,t)
	var recover := smoothstep(0.54,0.72,t) - smoothstep(0.72,1,t)
	if _slot == -1:
		tool.position = Vector3(161+32*wind-224*sweep,-121+56*strike-43*recover,-297-125*strike-48*sweep)
		tool.rotation = Vector3(-0.74+0.29*wind-0.64*strike,0.26+0.34*sweep,0.16-0.4*wind+0.77*sweep)
		return
	if _slot == Props.CLAWS:
		tool.position = Vector3(153+47*wind-284*sweep,-105+85*strike-74*recover,-265-117*strike-92*sweep)
		var open := 1.0 - smoothstep(0.0,0.28,t) + smoothstep(0.68,1.0,t)
		tool.rotation = Vector3(0.18-0.46*sweep+0.02*strike,0.54-0.35*wind+0.49*sweep-0.54*strike,-0.65+1.45*sweep+0.91*open)
		tool.rotation.z += 0.019*_level*sweep
		tool.get_node("Talons").rotation.y = -0.26-0.008*_level+0.44*strike+0.35*sweep
		tool.get_node("Talons/Shears").rotation.y = 0.34 - 0.43*strike
		return
	tool.position = Vector3(154+28*wind-141*sweep,-140+29*strike-64*recover,-315-54*strike-55*sweep)
	tool.rotation = Vector3(-0.79+0.17*wind-0.12*strike-0.78*sweep,0.07+0.17*sweep,0.06-0.3*wind+0.89*sweep)
	tool.rotation.z += 0.014*_level*(sweep-wind)
	var count := _segments.visible_instance_count
	var spacing := 89 + 22*(smoothstep(0.09,0.32,t) - smoothstep(0.55,0.94,t))
	for i in count:
		_segments.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3.UP*(99+i*spacing)))
	tool.get_node("Point").position.y = 99 + count*spacing

func _flail(tool: Node3D, t: float, time: float) -> void:
	var swing := smoothstep(0.07,0.41,t) - smoothstep(0.53,0.96,t)
	var turn := TAU*smoothstep(0.13,0.96,t)
	tool.position = Vector3(173-158*swing,-112+52*swing,-288-149*swing)
	tool.rotation = Vector3(-0.78-0.57*swing,-0.13+0.16*swing,-0.22+0.16*swing)
	tool.position += Vector3(0,5,-4)*_level
	tool.rotation.x += 0.018*_level*(1-swing)
	var anchor := Vector3(0,278,0)
	var local := tool.basis.transposed()
	var drift := sin(time*1.9)*0.09
	var axis: Vector3
	for i in _chain.visible_instance_count:
		var angle := turn - 0.35 - i*0.042*swing
		var resting := Vector3(-0.75+drift+0.025*i,-1,-0.17)
		var tangent := resting.lerp(Vector3(cos(angle),-0.02,-sin(angle)-0.66),swing).normalized()
		axis = local * tangent
		var twist := Basis(Quaternion(Vector3.UP,axis)) * Basis(Vector3.UP,i*PI/2)
		anchor += axis*26
		_chain.set_instance_transform(i,Transform3D(twist,anchor))
	var head: Node3D = tool.get_node("Thorns")
	head.position = anchor + axis*62
	head.basis = Basis(Quaternion(Vector3.DOWN,axis)) * Basis(Vector3.UP,turn+0.68+0.24*sin(time*2))

func _flash(gun: Node3D, muzzle: Vector3, age: float) -> void:
	halo.position = gun.transform * muzzle
	halo.basis = gun.basis * Basis(Vector3.BACK,_shot_at*43)
	halo.scale = Vector3.ONE * (1.0 - smoothstep(0.012,0.054,age)*0.72)

func _pistol(gun: Node3D, side: int, age: float, phase: float) -> void:
	var fired := _left_shot == (side < 0)
	var kick := smoothstep(0,0.023,age) * (1 - smoothstep(0.025,0.16,age)) if fired else 0.0
	var reload_t := clampf(loading*1.7 - (0.7 if side < 0 else 0.0),0,1)
	var tilt := sin(reload_t*PI)
	var eject := smoothstep(0.14,0.38,reload_t) - smoothstep(0.53,0.84,reload_t)
	gun.position = Vector3(side*(165-56*tilt),-137+kick*14+tilt*24+side*sin(phase)*3,-290+kick*28)
	gun.rotation = Vector3(0.09+0.19*kick+0.57*tilt,side*(0.24+0.12*tilt),side*(-0.12+0.88*tilt))
	gun.rotation += Vector3(0.009,0,side*0.015)*kick*_level
	gun.get_node("Slide").position.z = 37*kick + 24*eject
	gun.get_node("Magazine").position = Vector3(0,-145,33)*eject
	_arm(side,gun.position,gun.basis)
	if fired:
		_flash(gun,Vector3(0,63,-218),age)

func _stake(tool: Node3D, age: float) -> Vector3:
	var kick := smoothstep(0.0,0.037,age) * (1.0 - smoothstep(0.04,0.33,age))
	var tilt := sin(loading*PI)
	var reach := smoothstep(0.0,0.2,loading) - smoothstep(0.77,1.0,loading)
	var pull := smoothstep(0.22,0.41,loading) - smoothstep(0.57,0.76,loading)
	tool.position = Vector3(126,-182-tilt*19,-361+kick*42)
	tool.rotation = Vector3(0.068+0.12*kick+0.31*tilt,0.13,-0.05-0.79*tilt)
	tool.position += Vector3(5,-3,3*kick)*_level
	tool.rotation += Vector3(0.009*kick,0.01,-0.013)*_level
	tool.get_node("Ram").position.z = 59*kick + 37*reach
	var spike: Node3D = tool.get_node("Spike")
	spike.position.z = 500*(spike.scale.z-1) - 1440*(1-smoothstep(0.25,0.46,age))
	spike.visible = age > 0.27
	var cassette: Node3D = tool.get_node("Cassette")
	cassette.position = Vector3(-36*pull,-166*pull,24*pull)
	_flash(tool,Vector3(0,86,-513),age)
	return Vector3(0,19,-311).lerp(cassette.position + Vector3(0,0,-184),reach) + Vector3(-45,-52,0)*sin(PI*reach)
