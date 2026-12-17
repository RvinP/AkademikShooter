extends Node3D

const Trail = preload("res://pilgrimage.gd")
const Hunter = preload("res://clan_hunter.gd")
const Combat = preload("res://clan_combat.gd")
const ACTIONS := ["Spłosz mamuta", "Przerwij walkę okrzykiem", "Odciągnij bestię od rannego"]
const ANSWERS := ["Mamut zrywa się do ucieczki", "Oba klany słyszą obcego", "Bestia puszcza trop"]
var mammoth := preload("res://mammoth.gd").new()
var maw := preload("res://crag_maw.gd").new()
var tribe: Array[Hunter] = []
var site := -1
var time := 0.0
var called := -1.0
var _blood := MultiMeshInstance3D.new()
var _last_hit := -1.0
var _sound
var _viewer: Vector3
var _battles: Dictionary[int,Combat] = {}
var _battle: Combat
var _wound: Vector3

func _ready() -> void:
	visible = false
	add_child(mammoth)
	add_child(maw)
	for i in 7:
		var hunter := Hunter.new(i,int(i == 2 or i == 3),i == 1 or i == 2 or i == 5)
		add_child(hunter)
		tribe.append(hunter)
	var drop := SphereMesh.new()
	drop.radial_segments = 5
	drop.rings = 2
	var blood := StandardMaterial3D.new()
	blood.albedo_color = Color("9b0d13")
	blood.roughness = 0.23
	blood.emission_enabled = true
	blood.emission = Color("420002")
	drop.material = blood
	_blood.multimesh = MultiMesh.new()
	_blood.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_blood.multimesh.mesh = drop
	_blood.multimesh.instance_count = 32
	add_child(_blood)

func intervene() -> void:
	called = time

func advance(delta: float, viewer: Vector3, sound) -> void:
	if site == -1 or absf(global_position.z-viewer.z) > 100:
		if _battle and _battle.active:
			for fighter in _battle.fighters:
				fighter.saved = fighter.body.transform
		_battle = null
		site = -1
		visible = false
		for i in Trail.TOWNS.size():
			var town: Vector3 = Trail.TOWNS[i]
			if absf(town.z-viewer.z) > 99:
				continue
			global_position = town
			site = i
			visible = true
			mammoth.visible = i == 0
			maw.visible = i == 2
			time = 0
			_last_hit = -1
			if not _battles.has(i):
				_battles[i] = Combat.new(tribe,mammoth,maw)
			_battle = _battles[i]
			called = -1
			if _battle.active:
				called = 0
				for fighter in _battle.fighters:
					fighter.body.transform = fighter.saved
			break
	if not visible:
		return
	_sound = sound
	_viewer = to_local(viewer)
	if _battle.active or time > 0 or _viewer.length_squared() < 32*32:
		time += delta
	_blood.visible = false
	if _battle.active:
		if _last_hit >= 0:
			_impact(_last_hit,_wound,"impact")
		return
	var response := smoothstep(called,called+0.9,time) if called >= 0 else 0.0
	match site:
		0: _hunt(response)
		1: _fight(response)
		2: _rescue(response)
	var beat := 0.5+0.5*sin(time*3.1)
	_warrior(5,Vector3(7,0,-3),Vector3(9,0,-6),0,0.68*beat,0,0.45)
	_warrior(6,Vector3(10,0,-2),_viewer,0,0,0.47+0.2*beat)

func combat(delta: float, game) -> void:
	if not _battle:
		return
	var target := Vector3(_viewer.x,0,_viewer.z)
	if not _battle.active:
		if time < 1.2 or (called >= 0 and time-called < 2.6) or not _battle.nearby(target,game):
			return
		_battle.active = true
		called = time
		_last_hit = -1
		_sound.echo("call",global_position)
	_battle.advance(delta,time,target,game)

func offer(shot) -> void:
	if not _battle:
		return
	for fighter in _battle.fighters:
		if fighter.hp <= 0:
			continue
		var hit := _hit.bind(fighter)
		if fighter == _battle.animal:
			fighter.body.offer(shot,hit)
		else:
			var root := fighter.body.global_transform*Transform3D(Basis(Vector3.RIGHT,-1.56*fighter.fallen),Vector3.UP*0.2*fighter.fallen)
			shot.offer(root*Vector3(0,1.08,0.1),0.44,hit)
			shot.offer(root*Vector3(0,1.6,0.18),0.31,hit)
			shot.offer(root*Vector3.UP*0.48,0.35,hit)

func _hit(_tool: int, damage: int, fighter: Combat.Fighter) -> void:
	_battle.active = true
	called = time
	fighter.hp -= damage
	_wound = fighter.body.position + Vector3.UP*lerpf(1.3,0.3,fighter.fallen)
	if fighter == _battle.animal:
		_wound.y += 0.6
	_impact(time,_wound,"impact")

func _warrior(i: int, pos: Vector3, target: Vector3, speed: float, strike: float, guard: float, down := 0.0) -> void:
	_battle.fighters[i].fallen = down
	var actor := tribe[i]
	actor.position = pos
	actor.rotation.y = atan2(target.x-pos.x,target.z-pos.z)
	actor.pose(time,speed,strike,guard,down)

func _blow(at: float) -> float:
	return smoothstep(at-0.44,at,time)*(1.0-smoothstep(at,at+0.33,time))

func _impact(at: float, spot: Vector3, cue: String) -> void:
	var age := time-at
	if age < 0 or age > 0.76:
		return
	if at > _last_hit:
		_last_hit = at
		_sound.echo(cue,to_global(spot))
	_blood.show()
	for i in _blood.multimesh.instance_count:
		var velocity := Vector3(1.0+sin(i*13.8)*3.1,cos(i*0.45)*2.5,2.4*sin(i*2.7))
		var p := spot+velocity*age+Vector3.DOWN*age*age*5
		p.y = maxf(0.035,p.y)
		var size := Vector3(0.055,0.14,0.08)*(1.0-age/0.8)
		_blood.multimesh.set_instance_transform(i,Transform3D(Basis(Vector3.BACK,i+age*7).scaled_local(size),p))

func _hunt(warning: float) -> void:
	var rush := smoothstep(0,3.8,time)
	var escape := smoothstep(called,called+2.6,time) if called >= 0 else 0.0
	var fall := smoothstep(6.4,8.2,time)*(1.0-warning)
	_battle.animal.fallen = fall
	var prey := Vector3(-12,0,6-8*rush-7*escape)
	mammoth.position = prey
	mammoth.rotation.y = lerpf(2.42,3.42,rush)+0.4*warning
	mammoth.pose(time,maxf(sin(PI*rush),sin(PI*escape)),maxf(warning,_blow(3.8)),fall)
	for i in 5:
		var side := 1.0 if i%2 == 0 else -1.0
		var approach := smoothstep(0.3*i,2.5+0.45*i,time)
		var hit := 2.6+0.94*i
		var stab := _blow(hit)*(1.0-warning)
		var from := Vector3(-12+side*(7+i*0.2),0,11-4*i)
		var to := Vector3(-12+side*(3.3-stab*0.75+2*warning),0,1.8-1.6*i)
		var pos := from.lerp(to,approach)
		_warrior(i,pos,prey,sin(PI*approach),stab,warning)
		if called < 0 or hit < called:
			_impact(hit,Vector3(-12+side*1.4,1.95,to.z),"roar" if i == 4 else "impact")

func _fight(truce: float) -> void:
	var run := smoothstep(0,1.9,time)
	for i in 4:
		var side := 1.0 if i < 2 else -1.0
		var lane := 3.0 if i%2 == 0 else -3.0
		var hit := 2.1+1.57*(i%2)+0.82*int(i>=2)
		var strike := maxf(_blow(hit),_blow(hit+3.2) if i != 2 else 0.0)*(1.0-truce)
		var stagger := _blow(hit-0.57 if i >= 2 else hit+1.02)
		var down := smoothstep(5.32,6.1,time) if i == 2 and (called < 0 or called > 5.32) else 0.0
		var pos := Vector3(-12+side*(7.0-5.8*run-strike*0.5+stagger*0.4+truce*2.5),0,lane)
		var target := Vector3(-12-side,0,lane).lerp(_viewer,truce)
		_warrior(i,pos,target,maxf(sin(run*PI),sin(PI*truce)),strike,maxf(stagger,truce),down)
		for blow in [hit,hit+3.2]:
			if (called < 0 or blow < called) and (i != 2 or blow < 5):
				_impact(blow,Vector3(-12-side,1.45,lane),"crack")
	_warrior(4,Vector3(-7,0,7),Vector3(-12,0,1),0,0,1.0-truce,0.38)

func _rescue(warning: float) -> void:
	var charge := smoothstep(0.2,2.6,time)
	var recoil := maxf(_blow(3.6),_blow(5.6))*(1.0-warning)
	var retreat := maxf(smoothstep(5.6,8.8,time),warning)
	var bite := maxf(_blow(2.65),_blow(4.7))*(1.0-warning)
	var beast := Vector3(-18+6*charge-5*retreat+0.62*bite,0,-6+7*charge-6*retreat)
	maw.position = beast
	maw.rotation.y = 0.93-0.38*bite-2.94*retreat
	maw.pose(time,maxf(sin(charge*PI),sin(retreat*PI)),bite,recoil)
	var move := smoothstep(2,7,time)
	_warrior(1,Vector3(-7,0,2+7*move),beast,0,0,0,0.88)
	_warrior(0,Vector3(-6.3,0,3+7*move),Vector3(-7,0,2+7*move),0.23,0.3,0,0.35)
	for i in 3:
		var run := smoothstep(i*0.4,2.85+i*0.4,time)
		var thrust := _blow(3.6+i)
		var spot := Vector3(-6-3.1*run-thrust*0.62,0,(i-1)*1.6+2+6*(1-run))
		_warrior(2+i,spot,beast,sin(run*PI),thrust*(1.0-warning),1.0-thrust)
	if called < 0 or called > 2.65:
		_impact(2.65,Vector3(-8.9,1.43,2),"roar")
	if called < 0 or called > 5.6:
		_impact(5.6,Vector3(-10.4,1.88,1.3),"impact")
