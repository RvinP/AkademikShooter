extends SceneTree

const Swarm = preload("res://relic_swarm.gd")
const Props = preload("res://night_props.gd")
const EYE := Swarm.HEAD
const CHEST := Vector3(0, 1.12, 0)
var swarm := Swarm.new()
var trails := preload("res://night_trails.gd").new()
var camera := Camera3D.new()
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _place(positions: Array[Vector3]) -> void:
	swarm.zombies.clear()
	for p in positions:
		var zombie := Swarm.Zombie.new()
		zombie.position = p
		swarm.zombies.append(zombie)
	swarm.living = positions.size()

func _cast(slot: int, origin := EYE, direction := Vector3.FORWARD, level := 0) -> String:
	camera.position = origin
	camera.look_at(origin + direction)
	trails.begin(slot, camera, level)
	var result := swarm.use(slot, origin, direction, level)
	if trails.ballistic and result.is_empty():
		trails.miss(origin + direction * Props.reach(slot), 1)
	trails.finish()
	trails.advance(0.05)
	return result

func _run() -> void:
	var arena := StaticBody3D.new()
	var wall := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 5, 0.2)
	wall.shape = box
	wall.position = Vector3(0, 2.5, -10)
	arena.add_child(wall)
	root.add_child(arena)
	root.add_child(swarm)
	root.add_child(camera)
	root.add_child(trails)
	swarm.prepare(arena, Rect2(-16, -16, 32, 32))
	swarm.struck.connect(trails.impact)
	_blades()
	_shots()
	_ranges()
	_sweeps()
	_lightning()
	_evolution()
	_cover()
	print("RELICS: failed=", failures)
	quit(int(failures != 0))

func _blades() -> void:
	_place([Vector3(0, 0, -1.6), Vector3(1.05, 0, -1.2), Vector3(0, 0, -2.3)])
	_expect(_cast(Props.CLAWS, CHEST) == "torso" and trails.hits == 1 and swarm.living == 3, "Szpony ranią tylko bliski cel z przodu")
	_cast(Props.CLAWS, CHEST)
	_expect(swarm.zombies[0].dead and swarm.living == 2, "Drugie cięcie szponów zabija")
	_expect(_cast(Props.SWORD) == "head" and trails.hits == 2 and swarm.living == 0, "Miecz ścina także cel z boku")
	for level in range(1, Props.MAX_LEVEL + 1):
		_place([Vector3(0, 0, -2.4 - level * 0.6)])
		_expect(_cast(Props.SWORD, CHEST, Vector3.FORWARD, level - 1) == "", "Za krótki miecz: %d" % level)
		_expect(_cast(Props.SWORD, CHEST, Vector3.FORWARD, level) == "torso" and swarm.living == 0, "Dodatkowy kręg: %d" % level)

func _shots() -> void:
	_place([Vector3(0, 0, -6), Vector3(0, 0, -4)])
	_expect(_cast(Props.HARPOON, CHEST) == "torso" and swarm.living == 2, "Kotwa zaczepia żywy cel")
	for tick in 10:
		swarm.advance(1.0 / 60.0, Vector3.ZERO)
	_expect(swarm.zombies[1].position.z > -3.0 and swarm.zombies[0].position.z == -6, "Wciąganie tylko najbliższej ofiary")
	_place([Vector3(6, 0, -54), Vector3(6, 0, -56)])
	for shot in 3:
		_expect(_cast(Props.PISTOLS, CHEST + Vector3.RIGHT * 6) == "torso" and swarm.zombies[0].dead == (shot == 2), "Trzy kule w tułów")
	_expect(_cast(Props.PISTOLS, EYE + Vector3.RIGHT * 6) == "" and swarm.living == 1, "Zasięg pistoletów")
	_expect(_cast(Props.PISTOLS, Vector3(6, EYE.y, -2)) == "head" and not swarm.zombies[1].head, "Pojedynczy strzał w głowę")
	_place([Vector3(6, 0, -89), Vector3(6, 0, -91), Vector3(5.68, 0, -8), Vector3(6, 0, -3)])
	_expect(_cast(Props.STAKE, CHEST + Vector3.RIGHT * 6) == "torso" and trails.hits == 3, "Kołek przebija cele aż do granicy zasięgu")
	_expect(swarm.zombies[0].dead and not swarm.zombies[1].dead and not swarm.zombies[2].left and not swarm.zombies[2].dead and swarm.zombies[3].dead, "Kołek zabija w tułów, odrywa rękę")

func _ranges() -> void:
	for tool: int in [Props.HARPOON, Props.BELLOWS, Props.COIL]:
		var origin := EYE + Vector3.RIGHT * 7
		_place([Vector3(7, 0, -Props.reach(tool) - 0.3)])
		_expect(_cast(tool, origin) == "" and swarm.living == 1, "Cel poza zasięgiem: %d" % tool)
		_expect(_cast(tool, origin + Vector3.FORWARD) == "head" and swarm.living == 0, "Cel w zasięgu: %d" % tool)

func _sweeps() -> void:
	_place([Vector3(-2, 0, -4), Vector3(2, 0, -4), Vector3(0, 0, -8), Vector3(3, 0, -1), Vector3(0, 0, 2), Vector3(0, 0, 5)])
	_expect(_cast(Props.BELLOWS) == "head" and trails.hits == 3 and swarm.living == 3, "Ogień obejmuje wachlarz przed graczem")
	_expect(_cast(Props.BELLOWS) == "" and not trails.hits, "Ogień nie trafia ponownie martwych")
	_expect(_cast(Props.FLAIL) == "head" and trails.hits == 2 and swarm.living == 1 and not swarm.zombies[5].dead, "Młot obejmuje bok i tył, nie daleki cel")
	_place([Vector3(0, 3, -1)])
	for tool in Props.NOVA:
		_expect(_cast(tool) == "", "Inne piętro: %d" % tool)
	_expect(_cast(Props.BELLOWS, EYE, EYE.direction_to(Vector3(0, 3, -1) + EYE)) == "torso" and swarm.living == 0, "Ogień od dołu trafia najpierw w tułów")

	for tool in [Props.FLAIL, Props.BELLOWS, Props.COIL]:
		_place([Vector3(0, 0, -1), Vector3(0, 0, -3)])
		swarm.zombies[1].head_offset = Vector3(0.26, 1.52, 0)
		_expect(_cast(tool) == "head" and not swarm.living, "Przechylona głowa w zasięgu ataku %d" % tool)

func _lightning() -> void:
	var line: Array[Vector3] = []
	for i in 8:
		line.append(Vector3(4 * i, 0, -3))
	_place(line)
	_expect(_cast(Props.COIL, CHEST, Vector3.BACK) == "" and swarm.living == 8, "Pudło bez wyładowania na celach obok")
	_expect(_cast(Props.COIL, CHEST) == "torso" and trails.hits == 7 and swarm.living == 1 and not swarm.zombies[7].dead, "Łuk przeskakuje na sześć kolejnych celów")
	_place([Vector3(0, 0, -4), Vector3(4.6, 0, -4)])
	_cast(Props.COIL)
	_expect(swarm.living == 1 and swarm.zombies[0].dead, "Przerwa ponad 4,5 m zatrzymuje łuk")
	_place([Vector3(2, 0, -9), Vector3(2, 0, -11)])
	_cast(Props.COIL, Vector3(5, EYE.y, -9), Vector3.LEFT)
	_expect(swarm.zombies[0].dead and not swarm.zombies[1].dead, "Ściana pomiędzy widocznymi celami zatrzymuje łańcuch")
	_place([Vector3(4, 0, -11), Vector3(2, 0, -11)])
	_cast(Props.COIL, Vector3(4, EYE.y, -7))
	_expect(swarm.zombies[0].dead and not swarm.zombies[1].dead, "Łuk nie przeskakuje za róg niewidoczny dla gracza")

func _evolution() -> void:
	for level in range(1,8):
		var line: Array[Vector3] = []
		for i in 15:
			line.append(Vector3(2*i,0,-4))
		_place(line)
		_cast(Props.COIL,CHEST,Vector3.FORWARD,level)
		_expect(swarm.living == 8-level,"Każdy poziom łuku dokłada jeden cel")
		for kind in [Props.PISTOLS,Props.HARPOON]:
			_place([Vector3(0,0,-4),Vector3(0.65+0.55*level,0,-4)])
			_cast(kind,CHEST,Vector3.FORWARD,level-1)
			_expect(swarm.zombies[1].right and not swarm.zombies[1].wounds,"Jeszcze poza zasięgiem drugiego trafienia")
			_cast(kind,CHEST,Vector3.FORWARD,level)
			_expect(not swarm.zombies[1].right,"Z boku trafia najpierw w ramię sąsiada: %d / %d" % [kind,level])
			if kind == Props.HARPOON:
				_expect(swarm.zombies[1].shove.z > 0,"Drugi hak ciągnie w stronę gracza")
		_place([Vector3(0,0,-5),Vector3(8*tan(level*0.035),0,-8),Vector3(-8*tan(level*0.035),0,-8)])
		_cast(Props.STAKE,EYE,Vector3.FORWARD,level)
		_expect(trails.hits == 3 and not swarm.living,"Trzy różne kierunki salwy, cel liczony raz")
	for kind in [Props.CLAWS,Props.FLAIL,Props.BELLOWS]:
		var point := Vector3(0,0,-2.8) if kind == Props.CLAWS else Vector3(0,0,6.5)
		if kind == Props.BELLOWS:
			point = Vector3(4,0,-3)
		_place([point])
		_expect(_cast(kind) == "" and _cast(kind,EYE,Vector3.FORWARD,7) == "head","Nowy zasięg broni %d" % kind)

func _cover() -> void:
	_place([Vector3(0, 0, -10.8)])
	for tool in Props.NOVA:
		for level in [0,7]:
			_expect(_cast(tool,Vector3(0,EYE.y,-9.2),Vector3.FORWARD,level) == "" and not trails.hits and swarm.living == 1,"Ściana osłania przed bronią: %d" % tool)
	_place([Vector3(0, 0, -8), Vector3(0, 0, -12)])
	_cast(Props.STAKE, CHEST)
	_expect(swarm.zombies[0].dead and not swarm.zombies[1].dead, "Kołek przebija ciało, nie mur")
	trails.advance(1.0)
	_expect(not trails.visible, "Ślad po ataku znika")
