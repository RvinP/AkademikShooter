extends "res://hud.gd"

func _play() -> void:
	var time: float = game.elapsed
	if time < game.OPEN:
		var blink := 1.0 - smoothstep(0.27,1.68,time) + 0.64*exp(-absf(time-1.94)*11.0)
		_panel(Rect2(0,0,1280,720),Color(0.0,0.008,0.012,blink))
	elif game.outside < 0:
		_center("AKT 0     /     PRZED ŚWITEM",592,16,MINT)
		_center("W    Wyjdź z kapsuły",632,23)
	elif game.outside >= game.SILENCE + 5.0:
		_center("E    Powrót do akademika",652,21)

func _result() -> void:
	_panel(Rect2(0,0,1280,720),INK)
	_center("Przed świtem",279,52)
	_center("Wyjdź z kapsuły i rozejrzyj się po lesie. Po spotkaniu naciśnij E.",356,21,MINT)

func _pause_actions() -> Button:
	super()
	return _option(actions,"Pomiń prolog",KEY_ENTER)
