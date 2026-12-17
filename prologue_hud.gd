extends "res://hud.gd"

const Mouth = preload("res://forest_mouth.gd")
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
	var p: Vector3 = game.player.position - Mouth.EXIT
	p.y = 0
	var goal := Vector3.ZERO
	var side := -1.0 if p.x < 0 else 1.0
	if p.z < -10 and absf(p.x) < 21:
		goal = Vector3(side * 24, 0, -19)
	elif absf(p.x) > 5:
		goal = Vector3(side * 24 if p.z < 6 else 0.0, 0, 12)
	var local: Vector3 = game.player.to_local(Mouth.EXIT + goal)
	_panel(Rect2(26,24,202,48))
	draw_set_transform(Vector2(51,48), atan2(local.x,-local.z))
	draw_colored_polygon(_needle,GOLD)
	draw_set_transform(Vector2.ZERO)
	_text("Jaskinia",76,55,18,TEXT,true)
	_text("%d m" % ceili(p.length()),161,55,17,GOLD)

func _result() -> void:
	_panel(Rect2(0,0,1280,720),INK)
	_center("Przed świtem",279,52)
	_center("Idź śladem pochodni i wejdź do jaskini.",356,21,MINT)
	_center("WASD   Ruch          Shift   Bieg          Mysz   Rozglądanie się",414,18)

func _pause_actions() -> Button:
	super()
	return _option(actions,"Pomiń prolog",KEY_ENTER)
