extends "res://horde_replay.gd"

const Props = preload("res://night_props.gd")

func _run() -> void:
	change_scene_to_file("res://prologue.tscn")
	await scene_changed
	game = current_scene
	await _hold(8.5)
	var frame: Transform3D = game.camera.global_transform
	_press(KEY_ESCAPE)
	await _hold(0.6)
	_expect(game.camera.global_transform == frame and game.life == 100 and game.outside < 0,"Pauza w zbliżeniu zatrzymuje scenę, nie trwa walka")
	_press(KEY_ESCAPE)
	await _hold(3.9)
	_expect(game.slot == 0 and game.kit.hotbar.is_empty() and game.gear.visible,"Po wyjściu masz tylko nóż")
	_expect(game.threats.attacker >= 0 and game.life == 100 and game.outside < 1,"Pierwszy olbrzym ostrzega, zanim wychodzą łowcy")
	_press(KEY_Q)
	await _hold(1.7)
	_expect(game.life == 100 and game.player.position.z < 0,"Unik wyprowadza z pierwszego ciosu")
	await _hold(7.5)
	_expect(game.life < 100 and game.watchers.is_empty(),"W bezruchu drugi cios rani jeszcze przed przyjściem łowców")
	await _giant()
	var loadout: Array = game.kit.hotbar.duplicate()
	game._hurt(100)
	_expect(game.state == "lost","Śmierć na szlaku")
	if not await _enter(KEY_ENTER):
		quit(1)
		return
	_expect(game.player.position.z == -250 and game.life == 100 and game.kit.hotbar == loadout,"Powrót do najdalszego punktu z zebraną bronią")
	_expect(game.threats.slain == 2,"Pokonany olbrzym nie odradza się po powrocie")
	await _gate()
	_expect(game.underground and not game.elders.visible and game.kit.hotbar == loadout,"Do podziemnego lasu z bronią i bez gigantów")
	await _retaliation()
	await _gate()
	_expect(game.scene_file_path == "res://waves.tscn" and game.hotbar == loadout,"Z dolnego lasu do prób z tymi samymi broniami")
	game._hurt(100)
	if await _enter(KEY_ENTER):
		_expect(game.wave == 0 and game.hotbar == loadout,"Powtórka pierwszej próby nie usuwa zdobyczy z lasu")
	change_scene_to_file("res://descent.tscn")
	await scene_changed
	game = current_scene
	await _hold(29.6)
	_expect(not game.hunting and game.life == 100,"Łowcy ostrzegają, zanim zaatakują")
	await _hold(7.5)
	_expect(game.hunting and game.life < 100,"Bierny gracz zostaje zaatakowany również pod ziemią")
	await _banks()
	await _cover()
	print("CHECK_HUNT: failed=",failures)
	quit(int(failures != 0))

func _cover() -> void:
	change_scene_to_file("res://prologue.tscn")
	await scene_changed
	game = current_scene
	await _hold(8.2)
	_press(KEY_SPACE)
	_expect(game.camera.environment == null and game.camera.fov == 77 and game.outside == 0,"Pominięcie zbliżenia przywraca widok lasu i sterowanie")
	game.player.position = Vector3(32.4,0,-172)
	await _hold(2.15)
	_expect(game.life == 84,"Głaz Nosiciela sięga gracza u jego stóp")
	change_scene_to_file("res://descent.tscn")
	await scene_changed
	game = current_scene
	game.player.position = Vector3(28,0,-2440)
	await _hold(2.15)
	_expect(game.life == 100 and game.threats.attacker == game.threats.IDLE,"Skała przy wyjściu osłania przed rojem")

func _banks() -> void:
	for i in 2:
		change_scene_to_file("res://descent.tscn")
		await scene_changed
		game = current_scene
		var z: float = game.Trail.LAKES[i].z
		game.player.position = Vector3(game.Trail.road(z),0,z)
		await _hold(0.5)
		var enemy: int = game.threats.FLOCK if i == 0 else game.threats.CHOIR
		_expect(game.threats.attacker == enemy and game.life == 100,"Ostrzeżenie nad wodą %d" % i)
		await _hold(1.6)
		_expect(game.life == 90,"Rój i chór ranią na brzegach podziemnych jezior %d" % i)
	game.player.position = game.Trail.TOWNS[1]+Vector3(10,0,0)
	await _hold(3.0)
	_expect(game.life < 90,"Wojownik broni osady przy ognisku")

func _giant() -> void:
	var giant: Vector3 = game.Elders.POSITIONS[1]
	game.player.position = giant+Vector3.BACK*9
	await _look(giant+Vector3.UP*1.5,0.2)
	_click()
	await _hold(0.2)
	_expect(game.hit_time > 0 and not game.threats.slain,"Nóż trafia, ale nie przebija pancerza")
	for at: Vector3 in [Vector3(0,0,-52),Vector3(0,0,-156),Vector3(-38,0,-320)]:
		game.player.position = at
		await _hold(0.1)
	_expect(game.kit.hotbar == [Props.SWORD,Props.PISTOLS,Props.STAKE],"Miecz, pistolety i gwoździarka w kolejności zebrania")
	game.player.position = giant+Vector3.BACK*19
	await _look(giant+Vector3.UP*1.5,0.2)
	_press(KEY_3)
	_click()
	await _hold(0.1)
	_expect(game.hit_time > 0 and not game.threats.slain,"Zwykły pocisk nie przebija pancerza")
	await _hold(0.13)
	_press(KEY_4)
	_click()
	await _hold(0.3)
	_expect(game.threats.slain == 2 and not game.elders._elders[1].base.visible,"Gwoździarka pokonuje olbrzyma")

func _gate() -> void:
	game.player.position = game.Trail.Mouth.EXIT+Vector3.BACK
	await _look(game.Trail.Mouth.EXIT+Vector3.UP*1.62,0.2)
	_event(KEY_W,true)
	await scene_changed
	_event(KEY_W,false)
	game = current_scene
	await physics_frame

func _retaliation() -> void:
	await _hold(22.3)
	_expect(game.watchers.size() > 0 and not game.hunting,"Pierwsze wyjście zza drzew nie jest atakiem")
	_press(KEY_1)
	_click()
	await _hold(0.36)
	_expect(not game.hunting,"Pudło nie zwołuje watahy")
	var hunter = game.watchers[0]
	hunter.position = game.player.position+Vector3.FORWARD*3.0
	game.camera.look_at(hunter.position + Vector3.UP*0.36)
	var shot := preload("res://trail_shot.gd").new(game.camera,8.0,0.0)
	game.collect_targets(shot)
	_expect(shot.hit.is_valid() and shot.point.y < game.player.position.y+0.56,"Pocisk może dosięgnąć odsłoniętej goleni łowcy")
	game.camera.rotation = Vector3.ZERO
	_click()
	await _hold(0.1)
	hunter.position = game.player.position+Vector3.FORWARD*1.55
	await _hold(0.09)
	_expect(game.hunting and game.hit_time > 0 and hunter.fallen == 0,"Pierwsze cięcie wywołuje natychmiastowy odwet")
	await _hold(0.17)
	_click()
	await _hold(0.26)
	_expect(hunter.fallen > 0 and game.life == 100,"Drugie cięcie powala łowcę przed kontratakiem")
