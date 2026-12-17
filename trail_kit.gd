extends Node3D

const Trail = preload("res://pilgrimage.gd")
const Gear = preload("res://siege_gear.gd")
const Props = preload("res://night_props.gd")
const M = Props.M
const Shot = preload("res://trail_shot.gd")
const KNIFE := -1
const WEAPONS := {
	KNIFE: {damage = 28, width = 0.54, interval = 0.32, cue = "blade"},
	Props.SWORD: {damage = 60, width = 0.82, interval = 0.39, cue = "blade"},
	Props.PISTOLS: {damage = 22, width = 0.0, interval = 0.15, cue = "rifle"},
	Props.STAKE: {damage = 100, width = 0.0, interval = 0.78, cue = "marksman"}
}

var hotbar: Array[int] = []
var drops: Array[Props.Pickup] = []
var _taken := 0
var _nearest: Props.Pickup
var _ready_at := 0.0
var _trails := preload("res://night_trails.gd").new()

func setup(game) -> void:
	game.gear = Gear.new()
	game.gear.hide()
	game.gear.ready.connect(_stock.bind(game.gear), CONNECT_ONE_SHOT)
	add_child(_trails)

func save_loadout(game) -> Dictionary:
	return {hotbar = hotbar.duplicate(), selected = game.slot, taken = _taken, kit_underground = game.underground}

func restore(game, saved: Dictionary) -> void:
	hotbar.assign(saved.hotbar)
	game.slot = saved.selected
	if saved.kit_underground == game.underground:
		_taken = saved.taken
	_refresh()

func _stock(gear: Gear) -> void:
	var m := M.new()
	_place(m,gear,Props.SWORD,-52,0)
	_place(m,gear,Props.PISTOLS,-156,0)
	for town: Vector3 in Trail.TOWNS:
		_place(m,gear,Props.STAKE,town.z+20,1.25)
		_place(m,gear,Props.PISTOLS,town.z-8,-2.5)
		_place(m,gear,Props.SWORD,town.z-25,2.5)
	for z in [-106,-236,-350,-468,-610,-750,-898,-1020,-1145,-1280,-1420,-1550,-1710,-1830,-1953,-2080,-2205,-2340]:
		_place(m,gear,Props.KIT,z,-0.5)
	m.finish()
	m.free()

func _place(m: M, gear: Gear, kind: int, z: float, side: float) -> void:
	var item := Props.Pickup.new()
	item.position = Vector3(Trail.road(z)+side,1,z)
	item.kind = kind
	add_child(item)
	drops.append(item)
	m.at(item)
	if kind == Props.KIT:
		m.put(Vector3.ZERO,Vector3(0.58,0.38,0.23),0x8e3023)
		m.put(Vector3.UP*0.19,Vector3(0.61,0.08,0.25),0x583524)
		for dir in [-1,1]:
			m.put(Vector3.RIGHT*dir*0.21,Vector3(0.045,0.44,0.26),M.SAND)
		m.put(Vector3.ZERO,Vector3(0.26,0.08,0.25),Props.MINT,M.GLOW)
		m.put(Vector3.ZERO,Vector3(0.08,0.26,0.25),Props.MINT,M.GLOW)
	else:
		item.add_child(gear.pickup(kind))
		for dir in [-1,1]:
			m.beam(Vector3(0,0.61,0),Vector3(dir*0.22,0.82,0),0.05,M.LAMP,M.GLOW)
		var light := OmniLight3D.new()
		light.position = Vector3(0,0.45,0.38)
		light.light_color = Color("ffd18b")
		light.omni_range = 1.8
		light.light_energy = 0.74
		item.add_child(light)

func _refresh() -> void:
	for i in drops.size():
		var item := drops[i]
		item.visible = not (_taken & (1 << i)) and item.kind not in hotbar

func _collect(game) -> void:
	_nearest = null
	var best := 55.0*55.0
	for i in drops.size():
		var item := drops[i]
		if not item.visible:
			continue
		var offset: Vector3 = game.player.position - item.position
		var distance := offset.x*offset.x + offset.z*offset.z
		if distance > 55*55:
			continue
		item.rotation.y = atan2(offset.x,offset.z)
		item.position.y = 1.0 + 0.075*sin(game.elapsed*3 + item.position.z)
		if item.kind == Props.KIT and game.life >= 100:
			continue
		if distance > 1.85*1.85 or absf(game.player.position.y) > 2.0:
			if distance < best:
				best = distance
				_nearest = item
			continue
		_taken |= 1 << i
		if item.kind == Props.KIT:
			var gain := mini(50,100-game.life)
			game.life += gain
			game._notice("Opatrunek   +%d" % gain)
			item.hide()
		else:
			hotbar.append(item.kind)
			_select(game,hotbar.size())
			_refresh()
			var tip := "   /   Na gigantów" if item.kind == Props.STAKE else ""
			game._notice("%d   %s%s" % [game.slot+1,game.gear.names[item.kind],tip])
		game.sound.play("key")

func handle_input(event: InputEvent, game) -> void:
	if game.state == "play" and event is InputEventKey and event.pressed and not event.echo:
		var index: int = event.keycode - KEY_1
		if index >= 0 and index <= hotbar.size():
			_select(game,index)

func _select(game, index: int) -> void:
	if game.slot != index:
		game.slot = index
		game.swing = 0.0
		game.click_slot = -1

func advance(delta: float, game) -> void:
	game.hit_time = maxf(0,game.hit_time-delta)
	game.message_time -= delta
	_trails.advance(delta)
	_collect(game)
	var tool := KNIFE if game.slot == 0 else hotbar[game.slot-1]
	var weapon: Dictionary = WEAPONS[tool]
	var melee: bool = weapon.width > 0
	var fire: bool = (game.click_slot == game.slot or game.attacking) and game.elapsed >= _ready_at
	game.click_slot = -1
	game.gear.show()
	if fire:
		_ready_at = game.elapsed + weapon.interval
		game.swing = 1.0
	var before: float = game.swing
	game.swing = maxf(0,before-delta/weapon.interval)
	var contact: bool = before > 0.66 and game.swing <= 0.66 if melee else fire
	if contact and melee:
		_trails.previous_tip = game.gear.muzzle_world()
	if fire and not melee:
		game.gear.shoot(tool,game.step_phase,game.elapsed)
	else:
		game.gear.hold(tool,game.step_phase,1-game.swing,game.elapsed)
	if contact:
		_attack(game,tool,weapon)

func _attack(game, tool: int, weapon: Dictionary) -> void:
	game.sound.play(weapon.cue)
	var shot := Shot.new(game.camera,1.85 if tool == KNIFE else Props.reach(tool),weapon.width)
	game.collect_targets(shot)
	_trails.begin(Props.SWORD if tool == KNIFE else tool,game.camera,0)
	_trails.start = game.gear.muzzle_world()
	if shot.hit.is_valid():
		shot.hit.call(tool,weapon.damage)
		game.hit_time = 0.17
		game.sound.play("crack")
		_trails.impact(-1,"",shot.point,-game.camera.global_basis.z,false)
	elif _trails.ballistic:
		_trails.miss(shot.point,1)
	_trails.finish()

func draw(hud, game) -> void:
	if game.hurt > 0.28:
		hud.draw_rect(Rect2(0,0,1280,720),Color(0.85,0.12,0.04,game.hurt-0.28),false,58,true)
	hud._sight(0,536)
	var health: Color = hud.MINT if game.life > 40 else hud.RED
	hud._panel(Rect2(26,654,174,42))
	hud._text("ŻYCIE",41,680,15,hud.DIM,true)
	hud._text(str(game.life),136,681,18,health,true)
	hud._panel(Rect2(26,693,1.74*game.life,3),health)
	var selected: String = "Nóż krzemienny" if game.slot == 0 else game.gear.names[hotbar[game.slot-1]]
	hud._panel(Rect2(870,654,384,42))
	hud._text("LPM   "+selected,887,681,17)
	for i in hotbar.size()+1:
		var x := 1224-24*(hotbar.size()-i)
		hud._text(str(i+1),x,681,17,hud.GOLD if game.slot == i else hud.DIM,true)
		if game.slot == i:
			hud._panel(Rect2(x-2,686,15,2),hud.GOLD)
	if game.swing > 0:
		hud._panel(Rect2(870,693,384*(1-game.swing),3),hud.MINT)
	if _nearest and _nearest.visible:
		var local: Vector3 = game.player.to_local(_nearest.position)
		var angle := atan2(local.x,-local.z)
		var label: String = "Opatrunek" if _nearest.kind == Props.KIT else game.gear.names[_nearest.kind]
		var tip := "%s   %d m" % [label,ceili(Vector2(local.x,local.z).length())]
		if absf(angle) > 0.3:
			tip = "<   "+tip if angle < 0 else tip+"   >"
		hud._center(tip,681,17,hud.MINT if _nearest.kind == Props.KIT else hud.GOLD)
