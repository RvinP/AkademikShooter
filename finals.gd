extends Node3D

const Campus = preload("res://campus.gd")
const Club = preload("res://club.gd")
const Rector = preload("res://rector.gd")
const Sparks = preload("res://sparks.gd")
const Figure = preload("res://figure.gd")

signal damage
signal won
signal notice(text: String)
signal cue(name: String)
signal debris(point: Vector3)

var court := Campus.new()
var clubs: Array[Club] = []
var sparks := Sparks.new()
var gate: StaticBody3D
var fallen := 0
var rector: Rector
var boss_body: StaticBody3D
var health := 6
var age := 0.0
var charge := 0.0
var ending := 0.0
var viewer: Vector3

func _ready() -> void:
	add_child(court)
	add_child(sparks)
	gate = _solid(self, Vector3(0, 1.65, 7), Vector3(4, 3.3, 0.21))
	var frame := BoxMesh.new()
	frame.size = Vector3(1.95, 3.25, 0.2)
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color("275652")
	frame.material = timber
	for side in [-1, 1]:
		var leaf := MeshInstance3D.new()
		leaf.mesh = frame
		leaf.position.x = side
		gate.add_child(leaf)
	var plate := Label3D.new()
	plate.text = "POLITECHNIKA GDAŃSKA\nDZIEDZINIEC   /   II"
	plate.font_size = 58
	plate.pixel_size = 0.0038
	plate.modulate = Color("ffe2ac")
	plate.position.z = 0.12
	gate.add_child(plate)
	for i in court.galleries.size():
		var club := Club.new(i)
		court.galleries[i].add_child(club)
		clubs.append(club)
		club.landed.connect(_land.bind(club))
		club.cast.connect(_cast)
		for j in 3:
			court.panels[3 * i + j].set_meta("club", club)
	for item in court.scenery:
		item.set_meta("fragile", true)

func _solid(parent: Node3D, at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	parent.add_child(body)
	return body

func objective() -> String:
	if gate:
		return "Podejdź do głównego wejścia i otwórz drzwi"
	if rector:
		return "Skieruj błysk na mechanicznego Rektora" if health else "Zegar stanął"
	return "Rozbij błyskiem trzy świecące pola pod każdą galerią"

func heading() -> String:
	if gate:
		return "02    /    POLITECHNIKA GDAŃSKA"
	if rector:
		return "REKTOR CZASU    /    %d Z 6" % health
	return "KRUŻGANKI NA ZIEMI    /    %d Z 3" % fallen

func prompt(body: StaticBody3D) -> String:
	if not body:
		return ""
	if body == gate:
		return "E   Otwórz gmach"
	return "F   Rozbij" if body.has_meta("club") or body.has_meta("fragile") else ""

func interact(body: StaticBody3D, key: int) -> void:
	if body == gate and key == KEY_E:
		gate.collision_layer = 0
		gate.queue_free()
		gate = null
		cue.emit("door")
	elif key == KEY_F and (body.has_meta("club") or body.has_meta("fragile")):
		impact(body)

func impact(body: Node) -> bool:
	if not body or body.is_queued_for_deletion() or gate:
		return false
	if body == boss_body:
		if age < 0.9 or health == 0:
			return false
		health -= 1
		cue.emit("crack")
		debris.emit(boss_body.global_position)
		if health == 0:
			boss_body.collision_layer = 0
		return true
	if body is Figure:
		body.stun = 3.0
		return true
	if body.has_meta("club"):
		var club: Club = body.get_meta("club")
		club.remaining -= 1
		notice.emit("%s    /    Pozostało pól: %d" % [club.section.label,club.remaining])
	elif not body.has_meta("fragile"):
		return false
	cue.emit("crack")
	debris.emit(body.global_position)
	body.collision_layer = 0
	if body.has_meta("rubble"):
		body.get_parent().hide()
	body.queue_free()
	return true

func _cast(origin: Vector3, color: Color) -> void:
	sparks.launch(origin, viewer, color)
	cue.emit("near")

func _land(club: Club) -> void:
	fallen += 1
	var floor_piece := club.get_parent_node_3d()
	var rubble := _solid(floor_piece, Vector3(0,0.2,0), Vector3(10,1.14,3.5))
	rubble.set_meta("fragile", true)
	rubble.set_meta("rubble", true)
	cue.emit("door")
	debris.emit(club.global_position)
	notice.emit("%s schodzi z gry!" % club.section.label)
	if fallen == clubs.size():
		rector = Rector.new()
		add_child(rector)
		rector.position = Vector3(0,0,-9)
		boss_body = _solid(rector, Vector3.UP * 2, Vector3(2.6,4,1.9))
		notice.emit("Rektor Czasu! Unikaj świetlnych kul.")

func advance(delta: float, eye: Vector3) -> void:
	viewer = eye
	if gate:
		return
	if rector:
		_boss(delta)
	else:
		for club in clubs:
			club.advance(delta, viewer)
	if health > 0 and sparks.advance(delta, eye):
		damage.emit()

func _boss(delta: float) -> void:
	age += delta
	if health == 0:
		ending = minf(1, ending + delta)
		rector.rotation.x = ending * PI * 0.47
		rector.position.y = -1.6 * ending
		if ending == 1:
			won.emit()
	else:
		rector.position.x = 2.45 * sin(age * 0.76)
		rector.rotation.y = atan2(viewer.x - rector.position.x, viewer.z - rector.position.z)
		charge += delta / (2.65 if health > 3 else 1.75)
		if charge >= 1:
			charge -= 1
			_cast(boss_body.global_position, Color("ff8628"))
	rector.pose(age, charge, health)
