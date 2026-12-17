extends Control

const INK := Color(0.026, 0.044, 0.052, 0.91)
const TEXT := Color("f4f1de")
const DIM := Color("b9c9c4")
const GOLD := Color("ffcc59")
const MINT := Color("9af3da")
const RED := Color("ff8868")
var game
var font := ThemeDB.fallback_font
var heavy := FontVariation.new()
var menu: VBoxContainer
var back: Button
var actions: HBoxContainer
var tape := ShaderMaterial.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heavy.base_font = font
	heavy.variation_embolden = 1.15
	tape.shader = preload("res://vhs.gdshader")
	overlay(tape)

func overlay(effect: ShaderMaterial) -> void:
	var frame := ColorRect.new()
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	frame.material = effect
	frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	get_parent().add_child(frame)
	get_parent().move_child(frame,get_index())

func _text(value: String, x: float, y: float, size := 18, color := TEXT, bold := false) -> void:
	var face: Font = heavy if bold else font
	draw_string(face, Vector2(x+1,y+2), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0,0,0,0.64))
	draw_string(face, Vector2(x,y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _center(value: String, y: float, size := 18, color := TEXT) -> void:
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_text(value, (1280-width)/2, y, size, color)

func _panel(rect: Rect2, color := INK) -> void:
	draw_rect(rect, color)

func _draw() -> void:
	if not game:
		return
	match game.state:
		"play": _play()
		"lab": _lab()
		"title", "help": _cover()
		_: _result()

func setup_menu() -> void:
	menu = VBoxContainer.new()
	menu.position = Vector2(59,221)
	menu.add_theme_constant_override("separation",7)
	add_child(menu)
	_option(menu,"Nowa gra",KEY_F)
	_option(menu,"Pomoc",KEY_F1)
	_option(menu,"Student",KEY_K)
	_option(menu,"Galeria postaci",KEY_TAB)
	_option(menu,"Wyjdź",KEY_ESCAPE)
	back = _option(self,"Wróć do menu",KEY_ESCAPE)
	back.position = Vector2(59,596)
	back.hide()

func _option(host: Control, title: String, key: Key) -> Button:
	var button := Button.new()
	button.text = title
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(422,56)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_override("font",heavy)
	button.add_theme_font_size_override("font_size",22)
	var plain := StyleBoxFlat.new()
	plain.content_margin_left = 22
	plain.bg_color = Color(0.13,0.2,0.21,0.46)
	var active := plain.duplicate() as StyleBoxFlat
	active.bg_color = Color(0.19,0.25,0.24,0.97)
	active.border_width_left = 4
	active.border_color = GOLD
	button.add_theme_stylebox_override("normal",plain)
	button.add_theme_color_override("font_color",TEXT)
	for mode in ["focus","hover","pressed","hover_pressed"]:
		button.add_theme_stylebox_override(mode,active)
		button.add_theme_color_override("font_" + mode + "_color",GOLD)
	var hint := Label.new()
	hint.text = "ESC" if key == KEY_ESCAPE else OS.get_keycode_string(key).to_upper()
	hint.add_theme_color_override("font_color",DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.mouse_filter = MOUSE_FILTER_IGNORE
	button.add_child(hint)
	hint.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hint.offset_right = -21
	button.pressed.connect(game.menu_action.bind(key))
	button.mouse_entered.connect(button.grab_focus)
	host.add_child(button)
	return button

func sync_actions() -> void:
	if actions:
		actions.hide()
		actions.queue_free()
		actions = null
	if game.state not in ["pause","lost","won"]:
		return
	actions = HBoxContainer.new()
	actions.add_theme_constant_override("separation",12)
	add_child(actions)
	var primary: Button
	if game.state == "pause":
		primary = _pause_actions()
	else:
		primary = _option(actions,"Powtórz poziom" if game.state == "lost" else "Nowa gra",KEY_ENTER)
	_option(actions,"Wróć do menu",KEY_M)
	_option(actions,"Wyjdź z gry",KEY_X)
	for button: Button in actions.get_children():
		button.custom_minimum_size.x = 280
	actions.position = Vector2((1280-actions.get_combined_minimum_size().x)/2,585 if game.state == "pause" else 462)
	primary.grab_focus()

func _pause_actions() -> Button:
	return _option(actions,"Wznów",KEY_ESCAPE)

func sync_menu() -> void:
	var from_help := back.visible
	menu.visible = game.state == "title"
	sync_actions()
	back.visible = game.state in ["help","lab"]
	if game.state == "lab":
		back.text = "Wróć"
		back.position = Vector2(26,555)
		back.custom_minimum_size.x = 220
		back.size.x = 220
	elif back.visible:
		back.text = "Wróć do menu"
		back.position = Vector2(59,596)
		back.custom_minimum_size.x = 422
		back.grab_focus()
	elif menu.visible:
		menu.get_child(1 if from_help else 0).grab_focus()

func _cover() -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(601,0),Vector2(528,720),Vector2(0,720)]), PackedColorArray([INK]))
	if game.state == "help":
		_help()
		return
	_text("Ostatni termin",54,114,62,TEXT,true)
	_text("Oblężenie",59,165,23,MINT,true)
	_text("Prolog   /   Akademik   /   Dark Village   /   Stocznia",59,195,17,DIM)
	_text("↑  ↓   Wybierz",59,658,16,DIM)
	_text("Enter   Zatwierdź",317,658,16,DIM)

func _help() -> void:
	_text("Pomoc",55,90,52,TEXT,true)
	_text("Oblężenie",59,149,25,MINT,true)
	_text("Wyjdź z kapsuły. Gdy zza drzew wyjrzą",59,187,19)
	_text("ludzie, naciśnij E, by wejść do akademika.",59,215,19)
	_text("Zbieraj broń w biegu. Po trzecim bossie",59,257,19)
	_text("ruszaj do wsi, po szóstym do stoczni.",59,285,19)
	_panel(Rect2(59,316,422,1),DIM)
	var controls := [["WASD / mysz","Ruch i celowanie"],["Shift / Spacja / Q","Sprint, skok i unik"],["LPM / PPM","Atak i Supernowa"],["G","Krwawy żer: wyssij życie"],["R / E","Przeładuj lub użyj runy"],["Spacja / Ctrl","W stoczni: lot w górę / w dół"],["Esc / M","Pauza, potem wyjście do menu"]]
	for i in controls.size():
		_text(controls[i][0],59,361+i*43,17,GOLD,true)
		_text(controls[i][1],228,361+i*43,17)

func _lab() -> void:
	_panel(Rect2(26,26,310,142))
	var method := "LUDO HERO" if game.Figure.hero else "LOKALNE 3D"
	var change := "H   " if game.previous == "title" else ""
	_text("%s%s    /    %02d   Z   %02d" % [change, method, 1 + game.model.identity, game.model.CAST.size()], 47, 59, 15, GOLD, true)
	_text(game.model.CAST[game.model.identity].label, 45, 107, 36, TEXT, true)
	_text("%d cm     /     %s" % [roundi(game.model.height*100), ["zbliżenie", "3,2 m", "6 m"][game.distance_index]], 48, 144, 18, DIM)
	_panel(Rect2(945,26,309,142))
	_text("L       " + ("Światło neutralne" if game.neutral else "Światło korytarza"), 965, 66, 18, MINT)
	_text("C       " + ("Cień pod stopami" if game.contact else "Bez cienia"), 965, 102, 18)
	_text("Spacja     " + ("Zatrzymaj ruch" if game.moving else "Wznów ruch"), 965, 138, 18)
	_panel(Rect2(26,640,1228,54))
	_center("←  →   Postać          1  2  3   Odległość          A / D lub przeciągnij   Obrót  %03d°          TAB   Wróć" % (roundi(rad_to_deg(game.model.turn)) % 360), 674, 19)

func _objective() -> String:
	if game.finals:
		return game.finals.objective()
	if not game.has_key:
		return "217   /   Klucz w żółtej skrzynce"
	if not game.powered:
		return "218   /   Włącz prąd na ścianie naprzeciw drzwi"
	if game.beast:
		return "3   Supernowa    /    LPM na bestię    /    Pieczęcie: %d" % game.beast.seals.size()
	if game.unlocked:
		return "Wyjdź na schody po drugiej stronie sali"
	if not game.dean:
		return "Otwórz salę na końcu korytarza"
	var remaining := PackedStringArray()
	for title in game.EXAMS:
		if title not in game.passed:
			remaining.append(title)
	return "Terminale do zaliczenia:   " + "   •   ".join(remaining)

func _play() -> void:
	if game.hurt > 0.55:
		draw_rect(Rect2(0,0,1280,720),Color(0.85,0.12,0.04,(game.hurt-0.55)*0.58),false,58,true)
	if game.recoil > 0:
		_panel(Rect2(0,0,1280,720), Color(0.75,0.93,1.0,game.recoil*0.16))
	_panel(Rect2(26,24,568,72))
	var heading: String = "CEL   /   PIĘTRO 2"
	if game.finals:
		heading = game.finals.heading()
	elif game.dean:
		heading = "EGZAMINY   %d / %d" % [game.passed.size(), game.EXAMS.size()]
	_text(heading, 45, 49, 15, GOLD, true)
	_text(_objective(), 44, 80, 20, TEXT, true)
	_panel(Rect2(1119,24,135,58))
	var left := ceili(game.ROUND_TIME - game.round_time)
	_text("%02d:%02d" % [floori(left/60.0),left%60], 1144, 63, 27, RED if left < 16 else TEXT, true)
	_sight(game.recoil)
	if game.hint:
		var width := font.get_string_size(game.hint,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x + 38
		_panel(Rect2(640-width/2,405,width,47))
		_center(game.hint,436,19)
	_condition()
	_panel(Rect2(925,630,329,64))
	var gear: String = ["1    Aparat", "2    Projektor", "3    Supernowa"][game.slot]
	_text(gear, 945, 660, 21, TEXT, true)
	var caption: String = ["Pojedynczy błysk", "Błysk grupowy", "Błysk do 18 m" if game.finals else "Rozbija pieczęcie"][game.slot]
	if game.reload_left > 0:
		caption = "Przeładowanie"
	elif game.charges[game.slot] == 0:
		caption = "R   Przeładuj"
	_text(caption, 946, 682, 14, GOLD)
	_text("%d / %d" % [game.charges[game.slot], game.CAPACITY[game.slot]], 1157, 673, 25, TEXT, true)
	if game.reload_left > 0:
		_panel(Rect2(925,691,329*(1-game.reload_left/game.LOAD_TIME[game.slot]),3), GOLD)
	if game.exam:
		_panel(Rect2(420,549,440,58))
		_center("Egzamin %s     /     Zostań przy terminalu     %.1f s" % [game.exam.get_meta("title"), game.exam_left], 583, 18)
		_panel(Rect2(420,601,440*(1-game.exam_left/game.EXAM_TIME),6), MINT)
	elif game.round_time < 5:
		_panel(Rect2(411,650,458,39))
		_center("3   Supernowa      LPM   Błysk      R   Odnów" if game.finals else "1   Aparat      2   Projektor      LPM   Błysk      Esc   Pauza", 676, 16)

func _sight(recoil: float, notice_top := 146) -> void:
	var center := Vector2(640, 360)
	var mark := MINT if game.hit_time > 0 else TEXT
	for axis in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var unit: Vector2 = axis.rotated(PI/4) if game.hit_time > 0 else axis
		var start: Vector2 = center + unit * (5 + recoil * 8)
		draw_line(start, start + unit*8, INK, 4, true)
		draw_line(start, start + unit*8, mark, 2, true)
	if game.message_time > 0:
		var message_width := font.get_string_size(game.message,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x + 38
		_panel(Rect2(640-message_width/2,notice_top,message_width,49))
		_center(game.message, notice_top+34, 23, GOLD)

func _condition() -> void:
	_panel(Rect2(26,630,174,64))
	_text("KONDYCJA", 43, 656, 13, DIM, true)
	for n in 5:
		_panel(Rect2(43+29*n,668,24,10), (MINT if game.life > 40 else RED) if n*20 < game.life else Color("465256"))

func _result() -> void:
	_panel(Rect2(0,0,1280,720), Color(0.01,0.03,0.04,0.76))
	if game.state == "pause":
		_center("Pauza", 181, 60)
		_center(_objective(), 250, 22, MINT)
		_center("WASD   ruch       Shift   bieg       E   użyj       F   rozbij       R   przeładuj", 323, 21)
		_center("LPM   błysk          1   aparat do 14 m          2   projektor do 6,5 m", 365, 21)
		_center("3   Supernowa     /     Rozbij świetlne pola i unikaj kul." if game.finals else "Zostań przy terminalu przez 4 s. Po przerwie wznów egzamin klawiszem E.", 424, 20)
		_center("Tab   Obejrzyj postacie", 512, 22, GOLD)
	else:
		var title := "Sesja za Tobą!" if game.state == "won" else ("Koniec czasu" if game.life else "Dopadli cię")
		_center(title, 277, 59, MINT if game.state == "won" else RED)
		_center("Czas   %.1f s          Egzaminy   %d / %d          Błyski   %d          Zatrzymania   %d" % [game.first_time + game.round_time,game.passed.size(),game.EXAMS.size(),game.uses,game.stunned_count], 364, 23)
