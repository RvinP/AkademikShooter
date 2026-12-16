extends SceneTree

const Swarm = preload("res://relic_swarm.gd")
const Gear = preload("res://night_gear.gd")
const EYE := Vector3(0, 1.63, 25)
var swarm := Swarm.new()
var gear := Gear.new()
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

func _cast(slot: int, origin: Vector3, direction: Vector3) -> String:
	camera.position = origin
	camera.look_at(origin + direction)
	gear.hold(slot, 0, 1, 0)
	trails.begin(slot, camera)
	var result := ""
	match slot:
		Gear.PRISM: result = swarm.prism(origin, direction)
		Gear.BELL: result = swarm.bell(origin, direction)
		Gear.COMET: result = swarm.comet(origin, direction)
	trails.finish()
	trails.advance(0.05)
	return result

func _run() -> void:
	var campus := preload("res://campus.gd").new()
	root.add_child(campus)
	root.add_child(swarm)
	root.add_child(camera)
	camera.add_child(gear)
	root.add_child(trails)
	swarm.setup(campus)
	swarm.struck.connect(trails.impact)
	_place([Vector3(-2,0,21), Vector3(2,0,21), Vector3(0,0,18), Vector3(3,0,24), Vector3(0,0,27), Vector3(0,0,14)])
	_expect(_cast(Gear.PRISM, EYE, Vector3.FORWARD) == "head" and trails.hits == 3 and swarm.living == 3, "Wachlarz przed graczem")
	_expect(_cast(Gear.PRISM, EYE, Vector3.FORWARD) == "" and trails.hits == 0, "Bez powtórnego zaliczenia")
	_expect(_cast(Gear.BELL, EYE, Vector3.FORWARD) == "head" and trails.hits == 2 and swarm.living == 1, "Dzwon obejmuje bok i tył, nie daleki cel")
	_expect(not swarm.zombies[5].dead, "Poza zasięgiem fali")
	_place([Vector3(6,0,-5), Vector3(5,0,-5), Vector3(7.9,0,-5), Vector3(5,0,1)])
	var eye := Vector3(6,1.1,1)
	_expect(_cast(Gear.COMET, eye, Vector3.BACK) == "" and swarm.living == 4, "Pudło bez wybuchu")
	_expect(_cast(Gear.COMET, eye, Vector3.FORWARD) == "head" and trails.hits == 2 and swarm.living == 2, "Kometa wybucha przy trafieniu w tułów")
	_expect(swarm.zombies[0].dead and swarm.zombies[1].dead, "Środek wybuchu przy celu, nie przy graczu")
	for slot in [Gear.PRISM, Gear.BELL, Gear.COMET]:
		_expect(_cast(slot, Vector3(6,1.63,-5), Vector3.RIGHT) == "", "Galeria zatrzymuje: " + Gear.NAMES[slot])
	_place([Vector3(6,0,1.6), Vector3(7.8,0,-0.48)])
	_cast(Gear.COMET, Vector3(6,1.63,-5), Vector3.BACK)
	_expect(swarm.zombies[0].dead and not swarm.zombies[1].dead, "Kometa nie sięga za róg niewidoczny dla gracza")
	_place([Vector3(7.9,0,-2), Vector3(6,0,-0.7)])
	_cast(Gear.COMET, Vector3(7.9,1.63,3.2), Vector3.FORWARD)
	_expect(swarm.zombies[0].dead and not swarm.zombies[1].dead, "Widoczny przeciwnik za ścianą od strony wybuchu")
	print("RELICS: failed=", failures)
	quit(int(failures != 0))
