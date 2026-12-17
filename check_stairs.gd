extends "res://horde_replay.gd"

func _walk(key: Key, x: float, z: float) -> void:
	_event(key,true)
	for frame in 390:
		await physics_frame
		var p: Vector3 = game.player.position
		if absf(p.z-z if key == KEY_S else p.x-x) < 0.1:
			break
	_event(key,false)
	await _hold(0.13)
	var end: Vector3 = game.player.position
	_expect(Vector2(end.x-x,end.z-z).length() < 0.26,"Droga do %s: gracz utknął w %s" % [Vector2(x,z),end])

func _wing(side: int) -> void:
	var start := Vector3(side*34.52,0,14)
	var mid := Vector3(side*36,0,30)
	var gun: int = game.Props.COIL if side < 0 else game.Props.BELLOWS
	game.player.position = mid
	game._collect()
	_expect(not game.unlocked[gun],"Nie wolno zbierać przez strop")
	game.player.position = start
	var routes = game.swarm.routes
	_expect(routes.clear(start+Vector3.UP*1.6,start+Vector3(0,5.9,10)),"Strzał nad biegiem schodów")
	_expect(not routes.clear(start+Vector3.UP*1.6,start+Vector3(0,1.6,10)),"Stopnie zatrzymują strzał")
	await _walk(KEY_S,start.x,27)
	_expect(game.player.is_on_floor() and absf(game.player.position.y-4.8) < 0.05,"Wejście na piętro bez skoku")
	var across := KEY_D if side > 0 else KEY_A
	await _walk(across,mid.x,27)
	await _walk(KEY_S,mid.x,59)
	_expect(game.unlocked[gun] and game.player.position.y > 4.79,"Broń na galerii i przejście nad korytarzem")
	await _walk(across,side*37.48,59)
	await _walk(KEY_S,side*37.48,72)
	_expect(game.player.is_on_floor() and game.player.position.y < 0.05,"Powrót na parter drugimi schodami")

func _run() -> void:
	change_scene_to_file("res://waves.tscn")
	await scene_changed
	game = current_scene
	game.swarm.damage.disconnect(game._hurt)
	for side in [-1,1]:
		await _wing(side)
	print("CHECK_STAIRS: failed=",failures)
	quit(int(failures != 0))
