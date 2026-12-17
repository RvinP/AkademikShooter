extends "res://horde_replay.gd"

func _run() -> void:
	for corner: Vector3 in [Vector3(-77,0,-77),Vector3(77,0,77)]:
		change_scene_to_file("res://prologue.tscn")
		await scene_changed
		game = current_scene
		await _hold(5.2)
		_event(KEY_W,true)
		await _hold(0.65)
		_event(KEY_W,false)
		var paths = game.paths
		paths.chase(Vector3.ZERO)
		var nearest := Vector3.INF
		for i in paths.points.size():
			var point: Vector3 = paths.points[i]
			if paths.distance[i] > 0 and point.distance_squared_to(corner) < nearest.distance_squared_to(corner):
				nearest = point
		_expect(nearest.distance_to(corner) < 6.0,"Z polany da się dojść na skraj lasu")
		game.player.position = nearest
		game.player.velocity = Vector3.ZERO
		await _hold(20.0)
		for hunter in game.watchers:
			_expect(hunter.position.distance_to(nearest) < 21,"Ludzie nadchodzą z lasu przy graczu, nie z odległej kapsuły")
		await _hold(6.0)
		var close := 0
		for hunter in game.watchers:
			if hunter.position.distance_to(game.player.position) < 4.5:
				close += 1
		_expect(close >= 5 and game.life == 100 and game.player.position.y > -0.1,"Łowcy omijają drzewa i nie atakują przy granicy mapy")
	print("CHECK_FOREST: failed=",failures)
	quit(int(failures != 0))
