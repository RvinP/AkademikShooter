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

func _targets() -> void:
	var swarm := Swarm.new()
	swarm.routes = game.swarm.routes
	var eye := Vector3(0,1.12,19)
	var target := Swarm.Zombie.new()
	target.position = Vector3(0,0,17.4)
	swarm.zombies.append(target)
	swarm.living = 1
	for shot in 3:
		var hit := swarm.bullet(eye,Vector3.FORWARD,63,false)
		_expect(hit == "torso" and target.head and target.dead == (shot == 2),"Trzy trafienia w tułów bez utraty głowy")
	_expect(swarm.living == 0 and swarm.bullet(eye,Vector3.FORWARD,63,false).is_empty(),"Brak podwójnego zaliczenia")
	var close := Swarm.Zombie.new()
	close.position = target.position
	var flank := Swarm.Zombie.new()
	flank.position = Vector3(1.05,0,17.8)
	flank.yaw = atan2(-1.05,1.2)
	swarm.zombies.append(close)
	swarm.zombies.append(flank)
	swarm.living = 2
	swarm.blade(eye,Vector3.FORWARD,false)
	_expect(not close.dead and not flank.wounds,"Krótkie cięcie nie obejmuje boku")
	swarm.blade(eye,Vector3.FORWARD,false)
	_expect(close.dead and close.head and swarm.living == 1,"Drugie cięcie w korpus")
	swarm.blade(eye,Vector3.FORWARD,true)
	_expect(flank.dead and flank.head and swarm.living == 0,"Szerokie cięcie dwuręczne")
	var far := Swarm.Zombie.new()
	far.position = Vector3(0,0,13)
	swarm.zombies.append(far)
	swarm.living = 1
	var arm := swarm.bullet(eye+Vector3.RIGHT*0.32,Vector3.FORWARD,125,true)
	_expect(arm == "left" and not far.left and not far.dead,"Karabin wyborowy nie zamienia trafienia ręki na głowę")
	swarm.bullet(eye,Vector3.FORWARD,125,true)
	_expect(far.dead and far.head and swarm.living == 0,"Pojedynczy celny strzał w korpus")
	swarm.free()

func _run() -> void:
	change_scene_to_file("res://waves.tscn")
	await scene_changed
	game = current_scene
	await physics_frame
	_targets()
	_press(KEY_9)
	_expect(game.slot == 0 and not game.unlocked[Props.MARKSMAN],"Blokada karabinu przed zebraniem")
	_collect(Props.AMMO)
	_collect(Props.SWORD)
	_collect(Props.RIFLE)
	_collect(Props.MARKSMAN)
	var rifle: Dictionary = game.ammo[Props.RIFLE]
	var marksman: Dictionary = game.ammo[Props.MARKSMAN]
	_expect(rifle.reserve == 90 and marksman.reserve == 18,"Amunicja zebrana przed bronią zostaje w zapasie")
	_press(KEY_4)
	_press(KEY_R)
	_expect(game.reload_left == 0,"Pełnego magazynka nie trzeba przeładowywać")
	_primary(true)
	await physics_frame
	_expect(rifle.magazine == 29 and game.pitch > 0 and game.gear.halo.visible,"Strzał, odrzut i błysk lufy")
	await _hold(0.33)
	_primary(false)
	var rounds: int = rifle.magazine
	_expect(rounds < 29 and rounds > 24,"Seria z ograniczoną szybkostrzelnością")
	_press(KEY_R)
	await _hold(0.24)
	_press(KEY_ESCAPE)
	var remaining: float = game.reload_left
	_press(KEY_2)
	_click()
	await _hold(0.25)
	_expect(remaining > 0 and remaining == game.reload_left and game.slot == Props.RIFLE,"Pauza zatrzymuje przeładowanie")
	_press(KEY_ESCAPE)
	_press(KEY_2)
	await physics_frame
	_expect(game.reload_left == 0 and rifle.magazine == rounds and rifle.reserve == 90,"Zmiana sprzętu nie zużywa zapasu")
	_press(KEY_4)
	_press(KEY_R)
	_click()
	await physics_frame
	_expect(game.reload_left == 0 and rifle.magazine == rounds-1,"Strzał przerywa przeładowanie")
	_press(KEY_R)
	await _hold(1.55)
	_expect(rifle.magazine == 30 and rifle.reserve == 90-(31-rounds),"Uzupełnienie tylko brakujących nabojów")
	_press(KEY_9)
	_primary(true)
	await _hold(0.76)
	_primary(false)
	_expect(marksman.magazine == 5 and rifle.magazine == 30,"Jeden strzał wyborowy na naciśnięcie")
	_press(KEY_R)
	var stock: Dictionary = game.ammo.duplicate(true)
	game._enter_plaza(game.Checkpoint.new(game))
	await scene_changed
	game = current_scene
	await physics_frame
	_expect(game.slot == Props.MARKSMAN and game.ammo == stock and game.reload_left == 0,"Na kampus przechodzą naboje, nie niedokończone ładowanie")
	for item in game.props.drops:
		_expect(item.kind not in [Props.RIFLE,Props.MARKSMAN],"Brak powtórnej nagrody za zebraną broń")
	_collect(Props.HEAVY)
	_press(KEY_8)
	_click()
	await physics_frame
	_expect(game.slot == Props.HEAVY and game.next_use[Props.HEAVY] > game.elapsed,"Miecz z kampusu po pominięciu skrzydła")
	_press(KEY_9)
	marksman = game.ammo[Props.MARKSMAN]
	marksman.magazine = 0
	marksman.reserve = 2
	_click()
	await physics_frame
	_expect(marksman.magazine == 0 and game.next_use[Props.MARKSMAN] == 0,"Suchy strzał nie uruchamia ataku")
	_press(KEY_R)
	await _hold(2.1)
	_expect(marksman.magazine == 2 and marksman.reserve == 0,"Ostatnie dwa naboje bez tworzenia amunicji")
	game._hurt(100)
	if not await _enter(KEY_ENTER):
		quit(1)
		return
	_expect(game.ammo == stock and not game.unlocked[Props.HEAVY],"Porażka przywraca oba magazynki i oba zapasy z wejścia")
	print("ARSENAL: failed=",failures)
	quit(int(failures != 0))
