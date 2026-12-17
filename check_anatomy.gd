extends SceneTree

const Swarm = preload("res://relic_swarm.gd")
const Bodies = preload("res://revenants.gd")
const DT := 1.0 / 30.0
const EYE := Vector3(0, 1.63, 2.0)
const FAR := Vector3(0, 1.63, 24)
var arena := StaticBody3D.new()
var swarm := Swarm.new()
var failures := 0
var deaths := 0
var damage := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _run() -> void:
	root.add_child(arena)
	root.add_child(swarm)
	var wall := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(18, 3, 0.2)
	wall.shape = box
	wall.position = Vector3(0, 1.5, -2)
	arena.add_child(wall)
	swarm.struck.connect(func(_i, _part, _point, _ray, dead): deaths += int(dead))
	swarm.damage.connect(func(amount: int): damage += amount)
	_legs(1)
	_legs(-1)
	_cover_and_fatal_hits()
	_forms()
	_wave_pressure()
	print("ANATOMY: failed=", failures)
	quit(int(failures != 0))

func _place(forms := 1) -> void:
	swarm.prepare(arena, Rect2(-12, -12, 24, 24))
	swarm.reinforce(forms, Vector3.ZERO, forms)
	for z in swarm.zombies:
		z.position = Vector3.ZERO
		z.yaw = 0
		z.flank = 0
		z.stride = PI / 2
	deaths = 0
	damage = 0

func _legs(side: int) -> void:
	_place()
	var z := swarm.zombies[0]
	z.yaw = PI if side < 0 else 0.0
	var speed := z.speed
	var bodies := Bodies.new()
	root.add_child(bodies)
	bodies.setup(swarm.zombies, swarm.routes)
	bodies.pose(0.0, swarm.zombies, EYE)
	swarm.struck.connect(bodies.impact)
	var first := "left_leg" if side > 0 else "right_leg"
	var second := "right_leg" if side > 0 else "left_leg"
	var ray := EYE.direction_to(Vector3(0.11, 0.4, 0))
	_expect(swarm.strike(EYE, ray, false) == first, "Cięcie w nogę po obrocie: " + first)
	_expect(swarm.spark(EYE, ray) == "" and not z.get(first) and z.get(second), "Bez powtórnego odcięcia")
	_expect(not z.dead and z.head and swarm.living == 1 and deaths == 0, "Jedna noga wystarcza do pościgu")
	bodies.pose(DT, swarm.zombies, FAR)
	_expect(bodies._caps.visible_instance_count == 1 and bodies._pools.visible_instance_count > 0, "Kikut i ślad krwi")
	_expect(bodies._remnants.size() == 1 and bodies._remnants[0].start.x > 0.04, "Odpadła trafiona noga")
	swarm.advance(DT, Vector3(0, 0, side * 4))
	var step := z.position.length()
	_expect(step > 0 and step < speed * DT * 0.5, "Utykanie spowalnia pościg")
	bodies.pose(DT, swarm.zombies, FAR)
	var shot := Vector3(-0.11, 0.38, 2)
	_expect(swarm.spark(shot, Vector3.FORWARD) == second, "Utrata drugiej nogi: " + second)
	_expect(swarm.spark(EYE, Vector3.FORWARD) == "" and z.head and z.dead and swarm.living == 0 and deaths == 1, "Upadek bez dekapitacji, tylko jeden punkt")
	bodies.pose(0.7, swarm.zombies, EYE)
	var costume := bodies._actors[0].costume
	_expect(bodies._caps.visible_instance_count == 2 and costume.close[Bodies.HEAD].visible_instance_count == 1, "Oba kikuty i głowa na ziemi")
	bodies.pose(3.9, swarm.zombies, FAR)
	_expect(costume.distant[Bodies.HEAD].visible_instance_count == 1 and costume.distant[Bodies.LEFT_LEG].visible_instance_count == 0 and costume.distant[Bodies.RIGHT_LEG].visible_instance_count == 0, "Zmiana odległości nie przywraca nóg")
	bodies.free()

func _cover_and_fatal_hits() -> void:
	_place()
	var z := swarm.zombies[0]
	var shot := Vector3(0.11, 0.35, -1)
	z.position.z = -3
	_expect(swarm.spark(shot, Vector3.FORWARD) == "" and swarm.strike(shot, Vector3.FORWARD, false) == "" and z.left_leg, "Ściana chroni nogę przed strzałem i cięciem")
	z.position.z = 0
	var hit := swarm._aim(EYE, Vector3.FORWARD, 4.0)
	_expect(swarm._impact(hit) == "head" and swarm._impact(hit) == "" and not z.head and deaths == 1, "Trafienie głowy tylko raz")
	_place()
	hit = swarm._aim(Vector3(0, 1, 2), Vector3.FORWARD, 4.0)
	hit.fatal = true
	swarm._impact(hit)
	_expect(swarm.zombies[0].head and swarm.zombies[0].dead and swarm.living == 0 and deaths == 1, "Śmiertelny strzał w tułów zachowuje głowę")

func _forms() -> void:
	for kind in Swarm.TYPES.size():
		_place(Swarm.TYPES.size())
		var z := swarm.zombies[kind]
		swarm.zombies.assign([z])
		swarm.living = 1
		swarm.advance(DT, Vector3(0, 0, 4))
		if kind == Swarm.RUNNER:
			_expect(z.position.z > 2.45 * DT, "Sprinter wyprzedza zwykłych")
		if kind == Swarm.ASH:
			_expect(z.position.z > 1.7 * z.speed * DT, "Popielnik szarżuje z bliska")
		swarm.advance(DT, Vector3(0, 0, 1.65))
		_expect((damage > 0) == (kind == Swarm.ACID), "Tylko Żrący sięga z dystansu")
		z.cooldown = 0
		damage = 0
		swarm.advance(DT, Vector3(0, 0, 0.95))
		var strike := damage
		_expect((strike >= 16) == (kind == Swarm.BRUTE), "Najsilniejszy cios Siłacza")
		for frame in 18:
			swarm.advance(DT, Vector3(0, 0, 0.95))
		_expect((damage > strike) == (kind == Swarm.CONVICT), "Skazaniec szybko ponawia atak")
		z.cooldown = 0
		damage = 0
		var arm := Vector3(0.30 * z.width, 1.2, 2)
		_expect(swarm.spark(arm, Vector3.FORWARD) == "left", "Ręka: " + Swarm.TYPES[kind])
		swarm.advance(DT, Vector3(0, 0, 0.95))
		_expect(damage * 2 == strike, "Osłabienie po utracie ręki: " + Swarm.TYPES[kind])
		_expect(swarm.spark(EYE, Vector3.FORWARD) == "head" and deaths == 1, "Dekapitacja: " + Swarm.TYPES[kind])

func _wave_pressure() -> void:
	var player := Vector3(0, 0, 19)
	swarm.prepare(arena, Rect2(-55, -60, 110, 120))
	for wave in range(1, 7):
		var first := swarm.deployed
		var count := 40
		swarm.reinforce(count, player, wave)
		var kinds := {}
		var near_count := 0
		var far_count := 0
		for i in range(first, swarm.deployed):
			var z := swarm.zombies[i]
			kinds[z.variant] = true
			var route := swarm.routes.distance[swarm.routes.cell(z.position)] * Swarm.Routes.CELL
			_expect(route >= 6 and z.position.distance_to(player) >= 6.0, "Bezpieczne i dostępne miejsce wzmocnień")
			near_count += int(route <= 22.0)
			far_count += int(route > 40.0)
		_expect(kinds.size() == wave and kinds.has(wave - 1), "Nowy rodzaj w fali %d" % wave)
		_expect(near_count >= 26 and far_count > 0, "Nacisk w pobliżu i odległe grupy w fali %d" % wave)
	var bodies := Bodies.new()
	root.add_child(bodies)
	bodies.setup(swarm.zombies, swarm.routes)
	var start := Time.get_ticks_usec()
	for frame in 30:
		swarm.advance(DT, player)
		bodies.pose(DT, swarm.zombies, player)
	print("ANATOMY: 240 mixed, stationary target, swarm.advance + pose (headless): %.2f ms/frame" % ((Time.get_ticks_usec() - start) / 30000.0))
	bodies.free()
	swarm.stream([Vector3(5, 3, 3)], 6, 2, 1.9)
	swarm.advance(DT, player)
	_expect(swarm.deployed == 242 and swarm.zombies[241].variant == Swarm.RUNNER and swarm.zombies.back().variant == Swarm.ASH, "Okna zachowują rytm i skład fali")
