extends "res://hud.gd"

const Trail = preload("res://pilgrimage.gd")
const Mouth = Trail.Mouth
const BELOW := ["Zejście", "Obóz pod skałą", "Czarny Staw", "Las bez słońca", "Kamienny Krąg", "Zatopiony Chór", "Gęstwina", "Ostatni Ogień", "Wąwóz", "Brama Prób"]
var _needle := PackedVector2Array([Vector2(0,-12), Vector2(9,9), Vector2(0,5), Vector2(-9,9)])

func _play() -> void:
	var time: float = game.elapsed
	if game.contact:
		var blink := 1.0 - smoothstep(0.27,1.68,time) + 0.64*exp(-absf(time-1.94)*11.0)
		_panel(Rect2(0,0,1280,720),Color(0.0,0.008,0.012,blink))
		game.contact.draw(self,time)
	else:
		game.kit.draw(self,game)
		_compass()
		if game.outside < 6:
			_center("LPM   Atak        %s   Unik        Shift   Bieg        1–4   Broń" % game.Controls.label(KEY_Q),112,18)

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
	_text(BELOW[district] if game.underground else Trail.PLACES[district],78,50,18,TEXT,true)
	var goal := "Próby" if game.underground else "Jaskinia"
	_text("%s   %d m" % [goal,ceili(Vector2(p.x,p.z).length())],78,74,16,GOLD)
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
	if game.state == "lost":
		_center("Porażka",279,52,RED)
		_center("Powrót do punktu kontrolnego   /   %d m" % game.checkpoint,356,21,MINT)
		return
	_center("Pod ziemią" if game.underground else "Przed świtem",279,52)
	_center("Idź za ogniem do bramy prób." if game.underground else "Za trzecim obozem szukaj jaskini.",342,21,MINT)
	_center("%s   Ruch        Shift   Bieg        Spacja   Skok        %s   Unik" % [game.Controls.movement(),game.Controls.label(KEY_Q)],401,18)
	_center("LPM   Atak        1–4   Broń        E   Reakcja na szlaku",439,18)
	if game.testing:
		_center("I   Nieśmiertelność: " + ("wł." if game.immortal else "wył."),489,18,GOLD)

func sync_actions() -> void:
	super()
	if game.state == "lost":
		actions.get_child(0).text = "Wróć na szlak"

func _pause_actions() -> Button:
	var resume := super()
	_option(actions,"Do prób" if game.underground else "Do jaskini",KEY_N)
	return resume
