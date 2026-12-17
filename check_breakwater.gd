extends "res://check_routes.gd"

const STEP := 1.0 / 30.0
var stage := preload("res://breakwater.gd").new()
var camera := Camera3D.new()
var warnings := 0
var harm := 0

func _run() -> void:
	root.add_child(stage)
	root.add_child(camera)
	camera.position = Vector3(0, 26.1, 24)
	stage.warning.connect(func(): warnings += 1)
	stage.struck.connect(func(amount: int): harm += amount)
	var start := stage.aim
	var level := stage.height_at(camera.position)
	_advance(60)
	_expect(start != stage.aim and level != stage.height_at(camera.position), "Fale i żywy cel poruszają się")
	_expect(warnings == 0 and harm == 0, "Czas na pierwszy strzał")
	_windup()
	var danger := stage.danger
	var target := stage.aim
	await process_frame
	await process_frame
	_expect(stage.aim == target and stage.danger == danger, "Pauza zatrzymuje zamach i cel")
	_advance(32)
	_expect(stage.danger > 0.7 and harm == 0, "Gracz może uniknąć zapowiedzianego ciosu")
	_advance(20)
	_expect(warnings == 1 and harm >= 25 and harm <= 34, "Bezruch: jeden cios po ostrzeżeniu")
	var first := harm
	_windup()
	_advance(24)
	camera.position.x -= 7.0
	_advance(25)
	_expect(warnings == 2 and harm == first and stage.danger == 0.0, "Macka nie śledzi uniku w bok")
	camera.position = Vector3(0, 26.1, -8)
	stage.advance(9.5 - stage._age, camera.position)
	var outer: MeshInstance3D = stage._monster.eyes.back()
	var rim := outer.to_global(Vector3(-0.51, 0, 0))
	_expect(not stage.shoot(camera.position, camera.position.direction_to(rim)), "Brzeg oczodołu zasłania oko przed harpunem")
	_advance(900)
	_expect(harm >= 100 and stage.health == stage.maximum, "Samo czekanie zabija gracza, nie bestię")
	_windup()
	_rays()
	var before := harm
	var cues := warnings
	var last := stage.aim
	_advance(72)
	_expect(not stage.vulnerable and stage.aim.y < last.y - 40.0, "Po utracie oczu bestia tonie")
	_expect(harm == before and cues == warnings and stage.danger == 0.0, "Śmiertelny strzał przerywa zamach")
	print("CHECK_BREAKWATER: failed=", failures)
	quit(int(failures != 0))

func _advance(frames: int) -> void:
	for frame in frames:
		camera.position.y = stage.height_at(camera.position) + 2.1
		stage.advance(STEP, camera.position)

func _windup() -> void:
	var previous := warnings
	for frame in 150:
		if warnings > previous and stage.danger > 0.0:
			return
		_advance(1)
	_expect(false, "Brak kolejnego zamachu")

func _rays() -> void:
	var origin := camera.position
	camera.look_at(stage.aim)
	var center := root.get_visible_rect().get_center()
	var ray := camera.project_ray_normal(center)
	_expect(not stage.shoot(origin, -ray), "Strzał w przeciwnym kierunku")
	_expect(not stage.shoot(origin, origin.direction_to(stage.aim + Vector3.DOWN * 8.0)), "Pancerz chroni paszczę")
	var outer: MeshInstance3D = stage._monster.eyes.back()
	var edge := camera.unproject_position(outer.to_global(Vector3(0.34, 0, 0)))
	_expect(stage.shoot(origin, camera.project_ray_normal(edge)), "Widoczne skrajne oko można trafić poza środkiem")
	_expect(not stage.shoot(origin, origin.direction_to(outer.global_position)), "Zgaszone oko nie przyjmuje trafień")
	_expect(stage.health == stage.maximum - 1, "Obrażenia tylko za trafienie w żywe oko")
	for i in stage.maximum - 1:
		camera.position = Vector3(-32 if i % 2 else 32, 26.1, -8 if i % 3 else 40)
		stage.advance(0.0, camera.position)
		camera.look_at(stage.aim)
		ray = camera.project_ray_normal(center)
		var old := stage.aim
		_expect(stage.shoot(camera.position, ray), "Strzał z brzegu areny w oko %s" % old)
		_expect(stage.aim != old and not stage.shoot(camera.position, ray), "Cel zmienia się od razu; powtórka nie rani")
	_expect(stage.health == 0 and not stage.vulnerable, "Ostatnie oko kończy walkę")
