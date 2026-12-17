extends "res://horde_replay.gd"

func _clear_lane() -> void:
	for zombie in game.swarm.zombies:
		if not zombie.dead:
			zombie.position = Vector3(0,0,-18)

func _miss() -> void:
	_clear_lane()
	game.life = 54
	game.player.position = Vector3(10,0,24)
	var zombies = game.swarm.zombies
	zombies[0].position = Vector3(10,0,16)
	zombies[1].position = game.player.position + Vector3.BACK*2
	zombies[2].position = game.player.position + Vector3(-6,0,-0.5)
	_press(KEY_G)
	await physics_frame
	_expect(game.life == 54 and not game.defeated() and game.blood_ready <= game.elapsed,"Ściana, plecy i obrzeże poza kadrem chronią przed żerem; pudło nie zużywa czaru")
	_clear_lane()
	game.player.position = game.Grotto.START
	zombies[0].position = game.player.position+Vector3.FORWARD*13
	_press(KEY_G)
	await physics_frame
	_expect(not game.defeated() and game.blood_ready <= game.elapsed,"Wróg w kadrze, lecz poza zasięgiem")

func _horde() -> void:
	var zombies = game.swarm.zombies
	for i in 16:
		zombies[i].position = game.player.position+Vector3.FORWARD*2
	game.charges = 2
	game._supernova()
	for i in 5:
		zombies[16+i].position = game.player.position+Vector3.FORWARD*(7-i)
	_press(KEY_G)
	_press(KEY_ESCAPE)
	_press(KEY_G)
	await physics_frame
	_press(KEY_ESCAPE)
	await physics_frame
	_expect(game.defeated() == 16,"Pauza kasuje oczekujący czar i nie przyjmuje nowego")
	_press(KEY_G)
	await physics_frame
	_expect(not game.gear.visible and game.charges == 1 and game.life == 74,"Żer bez broni leczy za każdy cel, nie zużywa Supernowej")
	_expect(game.defeated() == 20 and not zombies[16].dead and game.hunt.boss and game.hunt.health == 16,"Cztery najbliższe ofiary przywołują bossa bez trafienia go tym samym czarem")
	_press(KEY_ESCAPE)
	var remaining: float = game.blood_ready-game.elapsed
	await _hold(0.15)
	_expect(remaining > 9.9 and remaining == game.blood_ready-game.elapsed,"Pauza zatrzymuje odnowienie i animację żeru")
	_press(KEY_ESCAPE)
	_press(KEY_G)
	await physics_frame
	_expect(game.life == 74 and not zombies[16].dead and game.hunt.health == 16,"Ponowne naciśnięcie nie omija odnowienia")
	game.elapsed = game.blood_ready-0.05
	await _hold(0.1)
	for i in 4:
		zombies[21+i].position = game.player.position+Vector3.FORWARD*(2+i)
	game.life = 98
	_press(KEY_G)
	await physics_frame
	_expect(game.life == 100 and game.hunt.health == 11 and game.defeated() == 23,"Boss zajmuje jedno z czterech miejsc nawet za hordą, leczenie nie przekracza 100")

func _run() -> void:
	change_scene_to_file("res://waves.tscn")
	await scene_changed
	game = current_scene
	await physics_frame
	await _miss()
	await _horde()
	game.hurt = 0
	game._hurt(100)
	if await _enter(KEY_ENTER):
		_expect(game.blood_sources.is_empty() and game.blood_ready <= game.elapsed and not game.defeated(),"Porażka przywraca gotowy czar bez dawnych ofiar")
	print("CHECK_BLOOD_RITE: failed=",failures)
	quit(int(failures != 0))
