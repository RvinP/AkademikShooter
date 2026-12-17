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
var title_font: SystemFont
var menu: VBoxContainer
var back: Button
var actions: HBoxContainer
var levels: VBoxContainer
var immunity: Button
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
		"levels": _levels()
		"title", "help": _cover()
		_: _result()

func setup_menu() -> void:
	title_font = SystemFont.new()
	title_font.font_names = PackedStringArray(["Baskerville","Palatino Linotype","Liberation Serif","DejaVu Serif"])
	menu = VBoxContainer.new()
	menu.position = Vector2(80,306)
	menu.add_theme_constant_override("separation",6)
	add_child(menu)
	_option(menu,"Nowa gra",KEY_F)
	_option(menu,"Wybór poziomu",KEY_T)
	_option(menu,"Pomoc",KEY_F1)
	_option(menu,"Galeria postaci",KEY_TAB)
	_option(menu,"Wyjdź",KEY_ESCAPE)
	levels = VBoxContainer.new()
	levels.position = Vector2(80,120)
	levels.add_theme_constant_override("separation",6)
	add_child(levels)
	_option(levels,"Las i obozy",KEY_1)
	_option(levels,"Jaskinia i podziemny las",KEY_2)
	_option(levels,"Kraina nad chmurami",KEY_3)
	_option(levels,"Oblężenie",KEY_4)
	_option(levels,"Wielki Potop",KEY_5)
	_option(levels,"Złoty plac",KEY_6)
	_option(levels,"Dno otchłani",KEY_7)
	immunity = _option(levels,"",KEY_I)
	sync_immunity()
	back = _option(self,"Wróć do menu",KEY_ESCAPE)
	back.hide()

func _option(host: Control, title: String, key: Key) -> Button:
	var button := Button.new()
	button.text = title
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(422,48 if host == levels else 56)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_override("font",heavy)
	button.add_theme_font_size_override("font_size",22)
	var plain := StyleBoxFlat.new()
	plain.content_margin_left = 22
	plain.bg_color = Color(0.10,0.18,0.16,0.55)
	var active := plain.duplicate() as StyleBoxFlat
	active.bg_color = Color("25433a")
	active.set_border_width_all(1)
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
	if host != actions:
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
		primary = _option(actions,_primary_label(),KEY_ENTER)
	_option(actions,"Wróć do menu",KEY_ESCAPE)
	_option(actions,"Wyjdź z gry",KEY_X)
	for button: Button in actions.get_children():
		button.custom_minimum_size.x = 280
	actions.position = Vector2((1280-actions.get_combined_minimum_size().x)/2,585 if game.state == "pause" else 462)
	primary.grab_focus()

func _primary_label() -> String:
	return "Powtórz poziom" if game.state == "lost" else "Nowa gra"

func _pause_actions() -> Button:
	return _option(actions,"Wznów",KEY_ENTER)

func sync_menu(previous: String = "") -> void:
	menu.visible = game.state == "title"
	levels.visible = game.state == "levels"
	back.visible = not menu.visible
	if menu.visible:
		menu.get_child({"levels":1,"help":2,"lab":3}.get(previous,0)).grab_focus()
		return
	var lab: bool = game.state == "lab"
	back.text = "Wróć" if lab else "Wróć do menu"
	back.position = Vector2(26,555) if lab else Vector2(80,638)
	back.custom_minimum_size.x = 220 if lab else 422
	back.reset_size()
	if levels.visible:
		levels.get_child(0).grab_focus()
	else:
		back.grab_focus()

func sync_immunity() -> void:
	immunity.text = "Nieśmiertelność: " + ("wł." if game.immortal else "wył.")

func _levels() -> void:
	_panel(Rect2(0,0,600,720),Color(0.018,0.029,0.035,0.90))
	draw_string(title_font,Vector2(78,67),"Wybór poziomu",HORIZONTAL_ALIGNMENT_LEFT,-1,50,TEXT)
	_text("TRYB TESTOWY",82,99,16,GOLD,true)
	_text("Oblężenie",80,574,17,GOLD,true)
	_text("B   Czarna dziura     U   Ulepsz za darmo",224,574,17)
	_text("Potop i dno",80,598,17,GOLD,true)
	_text("B   Superstrzał w słaby punkt",224,598,17)
	_text("Dno otchłani",80,622,17,GOLD,true)
	_text("1–4   Pełny arsenał od początku",224,622,17)

func _cover() -> void:
	if game.state == "help":
		_help()
		return
	var shade := Color("061713ef")
	var clear := Color(shade,0)
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(812,0),Vector2(730,720),Vector2(0,720)]),PackedColorArray([shade,clear,clear,shade]))
	draw_string(title_font,Vector2(76,144),"Ponad",HORIZONTAL_ALIGNMENT_LEFT,-1,90,TEXT)
	draw_string(title_font,Vector2(76,230),"koronami",HORIZONTAL_ALIGNMENT_LEFT,-1,104,TEXT)
	var stem := Vector2(291,275)
	for side in [-1,1]:
		var edge := Vector2(side,0)
		draw_line(stem+edge*24,stem+edge*211,Color(GOLD,0.65),1,true)
		draw_colored_polygon(PackedVector2Array([stem,stem+edge*6+Vector2.UP*8,stem+edge*19+Vector2.UP*10,stem+edge*11+Vector2.UP*2]),GOLD)
	draw_line(stem+Vector2.DOWN*6,stem+Vector2.UP*17,GOLD,2,true)
	_text("↑  ↓   Wybierz",80,638,17,DIM)
	_text("Enter   Zatwierdź",337,638,17,DIM)

func _help() -> void:
	const Controls = preload("res://bindings.gd")
	_panel(Rect2(0,0,1280,720),INK)
	_text("Pomoc",78,92,48,TEXT,true)
	_text("Las",80,161,25,MINT,true)
	_text("Masz tylko nóż. Unikaj ciosów olbrzymów,",80,199,19)
	_text("aż znajdziesz gwoździarkę. E: reaguj w obozie.",80,227,19)
	_text("Jaskinia i Oblężenie",80,263,25,MINT,true)
	_text("Idź za ogniem przez podziemny las. Zbieraj broń.",80,295,19)
	_text("Pokonaj sześć fal i rusz do złotej bramy.",80,323,19)
	_text("Podniebne wyspy",80,359,25,MINT,true)
	_text("Wyląduj przed zamkiem i naciśnij Enter.",80,391,19)
	_text("Złoty plac",80,427,25,MINT,true)
	_text("F   lot     PPM   promień     E   wstrząs     R   kop",80,459,19)
	_text("1–3   nagroda po bestii     Tab   zmień broń",80,487,19)
	_text("Wielki Potop",80,523,25,MINT,true)
	_text("Celuj w słabe punkty. Broni szukaj przy wrakach.",80,555,19)
	_text("Po uniku wypatruj kolejnego ataku.",80,583,19)
	_text("Wyciek? Przytrzymaj %s albo płyń do zbiornika." % Controls.label(KEY_R),80,611,19)
	_text("Sterowanie",653,92,25,MINT,true)
	var controls := [
		[Controls.movement() + " / mysz","Ruch i celowanie"],
		["Shift / Spacja","Sprint i skok"],
		[Controls.label(KEY_Q),"Unik w kierunku ruchu"],
		["1–8","Wybór broni w kolejności zebrania"],
		["LPM","Atak. Przytrzymaj, by strzelać serią."],
		["PPM","Supernowa"],
		[Controls.label(KEY_R),"Przeładuj pistolety lub gwoździarkę"],
		[Controls.label(KEY_G),"Krwawy żer: wyssij życie z wrogów"],
		["Spacja / Ctrl","W górę i w dół w locie i w głębi"],
		["Shift","Przyspiesz w locie i w wodzie"],
		["Esc lub " + Controls.label(KEY_P),"Pauza. %s wznawia, Esc wraca do menu." % Controls.label(KEY_P)]
	]
	for i in controls.size():
		_text(controls[i][0],653,133+i*30,18,GOLD,true)
		_text(controls[i][1],820,133+i*30,18)
	_text("Broń w głębi   /   1–4",653,473,25,MINT,true)
	_text("Gwóźdź Arki",653,505,18,GOLD,true)
	_text("Trafienie uzupełnia powietrze.",820,505,18)
	_text("Siedem Trąb",653,533,18,GOLD,true)
	_text("Wachlarz grotów. Odrzut cofa cię.",820,533,18)
	_text("Pieczęć Ciszy",653,561,18,GOLD,true)
	_text("Trafienie spowalnia bestię.",820,561,18)
	_text("Sąd Ostateczny",653,589,18,GOLD,true)
	_text("Trzymaj LPM do pełnego naładowania i puść.",820,589,18)
	_text("Trafienie łata skafander i chroni przed ciosem.",820,617,18)
	_text("Testy:  T   Wybór poziomu     T → 7   Dno otchłani",653,651,16,GOLD,true)
	_text("I   Nieśmiertelność     B   Czarna dziura w Oblężeniu",653,675,16,DIM)
	_text("B   W oceanie włącz superstrzał. Trafienie zabija jedną bestię.",653,699,16,DIM)

func _lab() -> void:
	_panel(Rect2(26,26,310,142))
	var method := "LUDO HERO" if game.Figure.hero else "LOKALNE 3D"
	_text("H   %s    /    %02d   Z   %02d" % [method, 1 + game.model.identity, game.model.CAST.size()], 47, 59, 15, GOLD, true)
	_text(game.model.CAST[game.model.identity].label, 45, 107, 36, TEXT, true)
	_text("%d cm     /     %s" % [roundi(game.model.height*100), ["zbliżenie", "3,2 m", "6 m"][game.distance_index]], 48, 144, 18, DIM)
	_panel(Rect2(945,26,309,142))
	_text("L       " + ("Światło neutralne" if game.neutral else "Światło lasu"), 965, 66, 18, MINT)
	_text("C       " + ("Cień pod stopami" if game.contact else "Bez cienia"), 965, 102, 18)
	_text("Spacja     " + ("Zatrzymaj ruch" if game.moving else "Wznów ruch"), 965, 138, 18)
	_panel(Rect2(26,640,1228,54))
	_center("←  →   Postać          1  2  3   Odległość          A / D lub przeciągnij   Obrót  %03d°          TAB   Wróć" % (roundi(rad_to_deg(game.model.turn)) % 360), 674, 19)

func _play() -> void:
	_sight(0.0)
	_condition()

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
		_center("Pauza", 300, 60)
	else:
		_center("Zwycięstwo" if game.state == "won" else "Porażka", 300, 60, MINT if game.state == "won" else RED)
