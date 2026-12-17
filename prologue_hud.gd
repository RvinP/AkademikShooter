extends "res://hud.gd"

const Trail = preload("res://pilgrimage.gd")
const Mouth = Trail.Mouth
var _needle := PackedVector2Array([Vector2(0,-12), Vector2(9,9), Vector2(0,5), Vector2(-9,9)])

func _play() -> void:
	var time: float = game.elapsed
	if time < game.OPEN:
		var blink := 1.0 - smoothstep(0.27,1.68,time) + 0.64*exp(-absf(time-1.94)*11.0)
		_panel(Rect2(0,0,1280,720),Color(0.0,0.008,0.012,blink))
	elif game.outside < 0:
		_center("AKT 0     /     PRZED ŚWITEM",592,16,MINT)
		_center("W    Wyjdź z kapsuły",632,23)
	else:
		_compass()

func _compass() -> void:
	var foot: Vector3 = game.player.position
	var target_z := foot.z - 14
	var heading := Vector3(Trail.road(target_z),0,target_z)
	var p := foot - Mouth.EXIT
	if p.z < 24:
		heading = Mouth.EXIT
		if absf(p.x) > 5:
			var side := signf(p.x)
			heading += Vector3(side*24 if p.z < 6 else 0.0,0,12)
	var local: Vector3 = game.player.to_local(heading)
	var district := (Trail.turn(foot.z)+1)/2
	_panel(Rect2(24,22,280,69))
	draw_set_transform(Vector2(51,57),atan2(local.x,-local.z))
	draw_colored_polygon(_needle,GOLD)
	draw_set_transform(Vector2.ZERO)
	_text(Trail.PLACES[district],78,50,18,TEXT,true)
	_text("Jaskinia   %d m" % ceili(Vector2(p.x,p.z).length()),78,74,16,GOLD)
	var echo = game.echoes
	if not echo.label.is_empty():
		var tip: String = echo.label
		if echo.kind != echo.NONE:
			var relative: Vector3 = game.camera.to_local(echo.focus)
			var angle := atan2(relative.x,-relative.z)
			var arrow := "  >" if angle > 0.48 else "<  " if angle < -0.48 else ""
			tip = "E    "+tip
			tip = arrow+tip if angle < 0 else tip+arrow
		_panel(Rect2(404,598,472,45))
		_center(tip,628,20,GOLD)

func _result() -> void:
	_panel(Rect2(0,0,1280,720),INK)
	_center("Przed świtem",279,52)
	_center("E   Reaguj na to, co dzieje się po drodze. Za trzecim obozem szukaj jaskini.",356,21,MINT)
	_center("WASD   Ruch          Shift   Bieg          Mysz   Rozglądanie się",414,18)

func _pause_actions() -> Button:
	super()
	return _option(actions,"Pomiń prolog",KEY_ENTER)
