extends "res://horde_replay.gd"

const Props = preload("res://night_props.gd")
const Swarm = preload("res://relic_swarm.gd")

func _collect(kind: int) -> void:
	for drop in game.props.drops:
		if drop.kind != kind or not drop.visible:
			continue
		var start: Vector3 = game.player.position
		game.player.position = drop.position
		game._collect()
		game.player.position = start
		_expect(not drop.visible,"Zebranie przedmiotu %d" % kind)
		return
	_expect(false,"Brak przedmiotu %d" % kind)

func _upgrade(level: int) -> void:
	var reach := Props.reach(Props.SWORD,game.gear.levels[Props.SWORD])
	if level <= 2:
		_collect(Props.SWORD)
	else:
		_press(KEY_1)
		_collect(Props.SHARD)
		_press(KEY_U)
	_expect(game.gear.levels[Props.SWORD] == level and Props.reach(Props.SWORD,game.gear.levels[Props.SWORD]) > reach,"Większy zasięg miecza +%d" % level)

func _targets() -> void:
	var swarm := Swarm.new()
	swarm.routes = game.swarm.routes
	var eye := Vector3(0,1.12,19)
	var target := Swarm.Zombie.new()
	target.position = Vector3(0,0,17.4)
	swarm.zombies.append(target)
	swarm.living = 1
	for shot in 3:
		var hit := swarm.use(Props.PISTOLS,eye,Vector3.FORWARD,0)
		_expect(hit == "torso" and target.head and target.dead == (shot == 2),"Trzy trafienia w tułów bez utraty głowy")
	_expect(swarm.living == 0 and swarm.use(Props.PISTOLS,eye,Vector3.FORWARD,0).is_empty(),"Brak podwójnego zaliczenia")
	var far := Swarm.Zombie.new()
	far.position = Vector3(0,0,13)
	swarm.zombies.append(far)
	swarm.living = 1
	var arm := swarm.use(Props.STAKE,eye+Vector3.RIGHT*0.32,Vector3.FORWARD,0)
	_expect(arm == "left" and not far.left and not far.dead,"Gwoździarka nie zamienia trafienia ręki na głowę")
	swarm.use(Props.STAKE,eye,Vector3.FORWARD,0)
	_expect(far.dead and far.head and swarm.living == 0,"Pojedynczy celny strzał w korpus")
	swarm.free()

func _run() -> void:
	change_scene_to_file("res://waves.tscn")
	await scene_changed
	game = current_scene
	await physics_frame
	_targets()
	_press(KEY_8)
	_expect(game.slot == 0 and not game.unlocked[Props.STAKE],"Blokada gwoździarki przed zebraniem")
	_collect(Props.AMMO)
	_collect(Props.SWORD)
	_collect(Props.PISTOLS)
	for level in range(1,5):
		_upgrade(level)
	_collect(Props.STAKE)
	_expect(game.hotbar == [Props.SWORD,Props.PISTOLS,Props.STAKE],"Bez pustych miejsc i duplikatów po zebraniu drugiego miecza")
	var pistols: Dictionary = game.ammo[Props.PISTOLS]
	var stake: Dictionary = game.ammo[Props.STAKE]
	_expect(pistols.reserve == 72 and stake.reserve == 18,"Amunicja zebrana przed bronią zostaje w zapasie")
	var victim = game.swarm.zombies[0]
	victim.position = game.player.position + Vector3.FORWARD * 2.8
	_click()
	await physics_frame
	_expect(not victim.dead and game.trails.life == 0,"Zamach przed uderzeniem nie zadaje obrażeń")
	_press(KEY_ESCAPE)
	await _hold(0.2)
	_expect(not victim.dead and game.trails.life == 0,"Pauza wstrzymuje zamach")
	_press(KEY_ESCAPE)
	await _hold(0.1)
	_expect(victim.dead and game.trails.life > 0 and game.trails.slot == Props.SWORD,"Uderzenie miecza przy kontakcie z przeciwnikiem")
	await _hold(0.34)
	_press(KEY_2)
	_press(KEY_R)
	_expect(game.reload_left == 0,"Pełnego magazynka nie trzeba przeładowywać")
	_primary(true)
	await physics_frame
	_expect(pistols.magazine == 23 and game.pitch > 0 and game.gear.halo.visible,"Strzał, odrzut i błysk lufy")
	_expect(game.trails.start.distance_to(game.gear.halo.global_position) < 0.001,"Smuga zaczyna się przy błysku lufy, również przy odrzucie")
	await _hold(0.33)
	_primary(false)
	var rounds: int = pistols.magazine
	_expect(rounds < 23 and rounds > 19,"Seria z ograniczoną szybkostrzelnością")
	_press(KEY_R)
	await _hold(0.24)
	_press(KEY_ESCAPE)
	var remaining: float = game.reload_left
	_press(KEY_1)
	_click()
	await _hold(0.25)
	_expect(remaining > 0 and remaining == game.reload_left and game.slot == Props.PISTOLS,"Pauza zatrzymuje przeładowanie")
	_press(KEY_ESCAPE)
	_press(KEY_1)
	await physics_frame
	_expect(game.reload_left == 0 and pistols.magazine == rounds and pistols.reserve == 72,"Zmiana sprzętu nie zużywa zapasu")
	_press(KEY_2)
	_press(KEY_R)
	_click()
	await physics_frame
	_expect(game.reload_left == 0 and pistols.magazine == rounds-1,"Strzał przerywa przeładowanie")
	_press(KEY_R)
	await _hold(1.55)
	_expect(pistols.magazine == 24 and pistols.reserve == 72-(25-rounds),"Uzupełnienie tylko brakujących nabojów")
	_press(KEY_3)
	_primary(true)
	await _hold(0.76)
	_primary(false)
	_expect(stake.magazine == 5 and pistols.magazine == 24,"Jeden strzał gwoździarki na naciśnięcie")
	_press(KEY_R)
	var stock: Dictionary = game.ammo.duplicate(true)
	game.checkpoint = game.Checkpoint.new(game)
	game._hurt(100)
	if not await _enter(KEY_ENTER):
		quit(1)
		return
	_expect(game.slot == Props.STAKE and game.ammo == stock and game.reload_left == 0,"Do punktu kontrolnego przechodzą naboje, nie niedokończone ładowanie")
	_collect(Props.PISTOLS)
	_expect(game.ammo[Props.PISTOLS].reserve == stock[Props.PISTOLS].reserve + 24 and game.gear.levels[Props.PISTOLS] == 1 and game.hotbar == [Props.SWORD,Props.PISTOLS,Props.STAKE],"Powtórny zestaw pistoletów daje zapas zamiast kolejnego miejsca")
	for level in range(5,8):
		_upgrade(level)
	game._pickup(Props.SWORD)
	_expect(game.gear.levels[Props.SWORD] == 7,"Maksymalny poziom miecza +7")
	_collect(Props.COIL)
	_press(KEY_4)
	_click()
	await physics_frame
	_expect(game.slot == Props.COIL and game.next_use[Props.COIL] > game.elapsed,"Defibrylator w kolejnym wolnym slocie")
	_press(KEY_3)
	stake = game.ammo[Props.STAKE]
	stake.magazine = 0
	stake.reserve = 2
	_click()
	await physics_frame
	_expect(stake.magazine == 0 and game.next_use[Props.STAKE] == 0,"Suchy strzał nie uruchamia ataku")
	await _hold(0.15)
	_expect(game.trails.life == 0,"Odłożony podczas zamachu defibrylator nie strzela")
	_press(KEY_R)
	await _hold(2.1)
	_expect(stake.magazine == 2 and stake.reserve == 0,"Ostatnie dwa naboje bez tworzenia amunicji")
	game.hurt = 0
	game._hurt(100)
	if not await _enter(KEY_ENTER):
		quit(1)
		return
	_expect(game.ammo == stock and not game.unlocked[Props.COIL] and not game.gear.levels[Props.PISTOLS],"Porażka przywraca oba magazynki i oba zapasy z wejścia")
	_expect(game.gear.levels[Props.SWORD] == 4,"Porażka przywraca zasięg miecza sprzed czwartej fali")
	_expect(game.hotbar == [Props.SWORD,Props.PISTOLS,Props.STAKE],"Porządek klawiszy po wczytaniu punktu kontrolnego")
	print("ARSENAL: failed=",failures)
	quit(int(failures != 0))
