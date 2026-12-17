extends "res://hud.gd"

const Keys = preload("res://bindings.gd")
const FLIGHT := "Spacja   wzlot         Ctrl   opadanie         Shift   przyspieszenie"

func _play() -> void:
	if not game.wings:
		_center("Wyjdź z tunelu",638,24,GOLD)
		return
	var goal: Vector3 = game.Garden.LANDING
	var local: Vector3 = game.player.to_local(goal)
	var flat := Vector2(local.x,local.z)
	var range_m := flat.length()
	var title := "Leć pod zamkową bramę"
	if range_m < 5:
		title = "Opuść się na dziedziniec" if local.y < 0 else "Wznieś się na dziedziniec"
	_panel(Rect2(27,25,345,78))
	_text(title,45,56,20,TEXT,true)
	_text("Do bramy %d m     /     Wysokość %d m" % [ceili(range_m),roundi(game.player.position.y)],45,84,15,GOLD)
	if range_m >= 5:
		var tip := Vector2(335,49) + flat.normalized()*14
		for side in [-1,1]:
			draw_line(tip,tip-flat.normalized().rotated(side*0.52)*24,MINT,3,true)
	if not game.camera.is_position_behind(goal):
		var mark: Vector2 = game.camera.unproject_position(goal + Vector3.UP*2)
		if Rect2(15,15,1250,690).has_point(mark):
			var shape := PackedVector2Array([mark+Vector2.UP*10,mark+Vector2.RIGHT*7,mark+Vector2.DOWN*10,mark+Vector2.LEFT*7,mark+Vector2.UP*10])
			draw_polyline(shape,INK,5,true)
			draw_polyline(shape,GOLD,2,true)
	_panel(Rect2(370,642,540,46))
	_center(FLIGHT,671,17)

func _primary_label() -> String:
	return "Na ocean" if game.state == "won" else super()

func _result() -> void:
	_panel(Rect2(0,0,1280,720),Color(0.026,0.044,0.052,0.61))
	if game.state == "pause":
		_center("Ponad koronami",205,54,GOLD)
		_center("Wyjdź ze skał. Wznieś się ponad korzenie i wyląduj przed zamkiem.",285,22)
		_center("%s   kierunek       Mysz   widok       Puść klawisze, aby zawisnąć" % Keys.movement(),348,19,MINT)
		_center(FLIGHT,392,19)
	else:
		_center("U WRÓT ZAĆMIENIA",226,18,GOLD)
		_center("Ponad koronami",309,62)
		if game.fight_time > 0:
			_center("Pokonani   %d          Czas od wejścia do jaskini   %.1f s" % [game.score,game.fight_time+game.elapsed],380,21,MINT)
		else:
			_center("Czas na wyspach   %.1f s" % game.elapsed,380,21,MINT)
