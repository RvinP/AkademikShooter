extends RefCounted

enum { RIFLE, SHOTGUN, STORM, MORTAR, REAPER, CHOIR, STAR, ORGAN, QUAKE, LIGHT, VIGOR }
const NAMES := ["Kadzielnica", "Siedmiolufowiec", "Lanca burzy", "Moździerz Słońca", "Żniwiarz", "Chór", "Gwiazda Zaranna", "Organy", "Kataklizm", "Przesilenie", "Odrodzenie"]
const TRAITS := ["Karabin", "Siedem strug", "Łańcuch piorunów", "Eksplozja", "Szerokie cięcie", "Samonaprowadzanie", "Implozja", "Salwa rakiet", "Większy wstrząs", "Szybszy promień", "Leczenie za zabójstwa"]
const TINT := [Color("ffbd70"),Color("ffdb84"),Color("5fefff"),Color("ff6821"),Color("ff2447"),Color("c899ff"),Color("96c5ff"),Color("ffe299")]
const DELAY := [0.14,0.55,0.19,0.86,0.42,0.23,1.14,0.48]
const DAMAGE := [1,2,4,13,9,5,50,5]
const WIDTH := [1.45,3.8,4.0,1.8,14.0,3.8,9.0,4.5]
const HEAT := [0.09,0.2,0.12,0.27,0.17,0.14,0.28,0.24]

var guns: Array[int] = [RIFLE]
var rank := [1,0,0,0,0,0,0,0,0,0,0]
var offers: Array[int] = []
var current := RIFLE
var bounty := 1
var heat := 0.0
var cooling := false
var kick := 0.0
var _wait := 0.0
var _ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.ZERO,1)

func roll(peal: int) -> void:
	var pool: Array[int] = [SHOTGUN,STORM,MORTAR,REAPER,CHOIR]
	pool.shuffle()
	offers = [pool.pop_back(), randi_range(QUAKE,VIGOR), pool.pop_back()]
	offers.shuffle()
	bounty = 2 if peal >= 6 else 1

func choose(game, option: int) -> void:
	if offers.is_empty():
		return
	var pick := offers[option]
	offers.clear()
	if pick < QUAKE:
		give(game,pick,bounty)
	else:
		rank[pick] += bounty
		if pick == VIGOR:
			game.life = mini(100,game.life+25*bounty)
		game._notice(NAMES[pick]+"   /   "+TRAITS[pick])
	game.sound.play("key")

func give(game, weapon: int, amount := 1) -> void:
	if not rank[weapon]:
		guns.append(weapon)
	rank[weapon] += amount
	_equip(game,weapon)
	game._notice(NAMES[weapon]+"   /   "+TRAITS[weapon])

func cycle(game, step: int) -> void:
	if guns.size() > 1:
		_equip(game,guns[posmod(guns.find(current)+step,guns.size())])

func _equip(game, weapon: int) -> void:
	current = weapon
	game.gear.equip(current)

func advance(game, delta: float) -> void:
	_wait = maxf(0,_wait-delta)
	kick = maxf(0,kick-delta/0.13)
	heat = maxf(0,heat-delta*(0.76 if cooling else 0.22))
	if heat == 0:
		cooling = false
	if _wait == 0 and not cooling and (game.attacking or game.click_slot >= 0):
		game.sound.play("salvo")
		_wait = DELAY[current]
		kick = 1.0
		heat = minf(1,heat+HEAT[current])
		cooling = heat >= 1
		_fire(game)
	game.gear.pose(game.elapsed,game.step_phase,game.player.get_real_velocity().length_squared() > 0.1,kick,heat,1.0-game.flood)

func _fire(game) -> void:
	var view: Transform3D = game.camera.get_camera_transform()
	var aim := -view.basis.z
	var color: Color = TINT[current]
	var count := 1
	if current == SHOTGUN:
		count = 7
	elif current == ORGAN:
		count = 5
	elif current == CHOIR:
		aim = view.origin.direction_to(_target(game,view.origin))
	var power: int = DAMAGE[current] + (rank[current]-1)*2
	for i in count:
		var direction := aim
		if i > 0:
			var angle := TAU*i/(count-1)
			direction = (aim+(view.basis.x*cos(angle)+view.basis.y*sin(angle))*(0.09 if current == SHOTGUN else 0.19)).normalized()
		var point := _trace(game,view,direction,power,WIDTH[current],color,false)
		match current:
			MORTAR, ORGAN, STAR:
				var radius := 17.0 if current == ORGAN else (72.0 if current == STAR else 30.0)
				game.explode(point,radius,power,color)
			STORM:
				var next := _target(game,point)
				if game.legion.living and next.distance_squared_to(point) < 70*70:
					game.nova.beam(point,next,color,0.24)
					game.legion.blast(next,17,power)
			REAPER:
				game.nova.pulse(view.origin+direction*14,16,color)
			CHOIR:
				game.legion.blast(point,13,power)

func _target(game, origin: Vector3) -> Vector3:
	if game.legion.living:
		return game.legion.nearest(origin)
	return game.boss.to_global(game.boss.HEAD)

func lance(game) -> void:
	var view: Transform3D = game.camera.get_camera_transform()
	var point := _trace(game,view,-view.basis.z,21,10,Color("6deaff"),true)
	game.explode(point,53,24,Color("6deaff"))
	game.basilica.smite(point)
	game.surge = 1.0
	game.sound.judgement(4)

func _trace(game, view: Transform3D, direction: Vector3, power: int, width: float, color: Color, piercing: bool) -> Vector3:
	var boss = game.boss
	var start := view.origin
	var end := start+direction*1100
	_ray.from = start
	_ray.to = end
	var land: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(_ray)
	if not land.is_empty():
		end = land.position
	if boss.health > 0:
		var head: float = boss.hit_distance(start,direction,boss.HEAD,1.55)
		var body: float = boss.hit_distance(start,direction,boss.BODY,3.2)
		var distance := minf(head,body)
		if distance < start.distance_to(end):
			var hit := start+direction*distance
			boss.damage(game,(33 if head <= body else 21) if piercing else power*(3 if head <= body else 1))
			if piercing:
				game.nova.pulse(hit,14,color)
				game.ground.strike(boss.position,9)
			else:
				end = hit
	elif game.legion.living:
		var struck: int = game.legion.beam(start,end,width,maxi(3,power))
		if struck:
			game.hit_time = 0.12
		if not piercing and game.legion.living:
			var range_to_pack: float = start.distance_to(game.legion.nearest(start))
			end = start+direction*minf(range_to_pack,start.distance_to(end))
			game.legion.blast(end,6,maxi(power,3))
	if piercing or current in [MORTAR,ORGAN,STAR]:
		end = game.basilica.skyline.impact(start,end)
	elif not land.is_empty() and end.is_equal_approx(land.position):
		game.ground.strike(end,1.6)
	var muzzle := view * Vector3(0.18,-0.13,-0.62)
	game.nova.beam(muzzle,end,color,0.45 if piercing else (0.022 if current == RIFLE else 0.11))
	return end
