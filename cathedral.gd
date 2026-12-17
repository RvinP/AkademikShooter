extends "res://masonry.gd"

const MARBLE := 0xede1ca
const TIVOLI := 0xd7c3a6
const OCHRE := 0xb49b7e
const SHADE := 0x806c59
const SOFFIT := 0x56493f
const RECESS := 0x211d1d
const BRONZE := 0x514137
const GILT := 0xe9bd6c
const LEAD := 0x566774
const SEAM := 0x354655
const BROCADE := 0x94222b
const SIDES := [-1, 1]
const RIBS := 16
const MERIDIAN := 1.16

var _round: int
var _shell: int
var _rib: int

func build(host: Node3D, stone: ShaderMaterial) -> void:
	_profiles()
	var portico := _section(host, "Loggia", 0, -331)
	_facade(portico, 68, 11, "PAVLVS V BVRGHESIVS ROMANVS")
	_portal(0, 6.7, true)
	for side: int in SIDES:
		_portal(side * 19.5, 5.2)
		_order(side * 10, true)
		_order(side * 29, true)
	_pediment(Vector3(0, 48, 6.4), 33.6, 9.6)
	_arms(Vector3(0, 51.8, 7.7))
	for x: float in [-29, -19.5, -10, 0, 10, 19.5, 29]:
		_saint(x, x)
	for side: int in SIDES:
		var flank := "West" if side < 0 else "East"
		var gallery := _section(host, "Gallery" + flank, side * 52, -331)
		_facade(gallery, 36, 7, "PRINCIPIS APOST" if side < 0 else "PONT MAX AN MDCXII")
		for edge: int in SIDES:
			var bay := edge * 8.6
			_portal(bay, 4.65)
			put(Vector3(bay, 52.6, 5.2), Vector3(6.3, 6.2, 1), OCHRE)
			put(Vector3(bay, 52.6, 5.8), Vector3(5, 5, 0.3), RECESS)
			put(Vector3(bay, 56, 5.6), Vector3(7.4, 0.8, 2.3), MARBLE)
			_order(edge * 15, edge == -side)
			_saint(edge * 15, edge * 15 + side * 52)
		_order(0, true)
		_saint(0, side * 52)
		var tower := _section(host, "Clock" + flank, side * 84, -331)
		_facade(tower, 28, 10, "IN HONOREM" if side < 0 else "PONT VII")
		_portal(0, 6.6)
		for edge: int in SIDES:
			_order(edge * 10, false)
		_clock(side)
		at(tower, Vector3(side * 14, 0, -2.5), side * PI / 2)
		_bays(25, 2)
		var chapel := _section(host, "Chapel" + flank, side * 73, -374)
		_body(chapel, 50, 56, 49)
		at(chapel, Vector3(side * 25, 0, 0), side * PI / 2)
		_bays(56, 4)
		_cupola(chapel, 49, 0.49)
		_apse(_section(host, "Transept" + flank, side * 90, -436), side * PI / 2, 34, 42)
	var crossing := _section(host, "Cupola", 0, -404)
	_body(crossing, 96, 116, 60)
	_cupola(crossing, 60, 1.0)
	_apse(_section(host, "Choir", 0, -484), PI, 22, 22)
	finish(stone)

func _section(host: Node3D, title: String, x: float, z: float) -> Node3D:
	var part := Node3D.new()
	part.name = title
	part.position = Vector3(x, 0, z)
	host.add_child(part)
	return part

func _facade(part: Node3D, width: float, front: float, text: String) -> void:
	at(part, Vector3.BACK * front)
	var depth := front + 15.0
	put(Vector3(0, 22, 0.5 - depth * 0.5), Vector3(width, 52, depth + 1), OCHRE)
	put(Vector3(0, 53, 2.5 - depth * 0.5), Vector3(width, 10, depth + 5), TIVOLI)
	for i in 20:
		var tread := 29.0 - front - i * 0.51
		put(Vector3(0, i * 0.2 + 0.1, tread * 0.5), Vector3(width, 0.2, tread), TIVOLI if i % 5 else OCHRE)
	for y in [4.6, 12.9, 20.8, 35.1]:
		put(Vector3(0, y, 0.91), Vector3(width, 0.65, 0.82), TIVOLI)
	for band in [[40.8, 1.0, 7.5, SHADE], [41.7, 0.9, 7.9, MARBLE], [43.7, 3.2, 7.3, TIVOLI], [45.7, 0.8, 7.8, MARBLE], [46.5, 0.8, 7.5, SOFFIT], [47.4, 1.0, 8.6, MARBLE], [48.1, 0.45, 8.9, OCHRE], [57.2, 0.8, 5.7, SHADE], [58.1, 1.0, 6.4, MARBLE]]:
		put(Vector3(0, band[0], band[2] * 0.5), Vector3(width, band[1], band[2]), band[3])
	for i in int(width / 2):
		put(Vector3(i * 2 + 1 - width * 0.5, 46.5, 7.7), Vector3(1.2, 1, 1.3), TIVOLI)
	var latin := TextMesh.new()
	latin.text = text
	latin.font_size = 48
	var bounds := latin.get_aabb()
	var fit := Vector3((width - 4.5) / bounds.size.x, 1.85 / bounds.size.y, 1)
	_meshes.append(latin)
	put(Vector3(0, 43.7, 7.35) - bounds.get_center() * fit, fit, SOFFIT, STONE, _meshes.size() - 1)
	_rail(Vector3(0, 58.6, 4.7), width, 2.4)

func _order(x: float, round_shaft: bool) -> void:
	var foot := Vector3(x, 4, 4.1)
	var shape := DRUM if round_shaft else BOX
	put(foot + Vector3(0, 18, -2.5), Vector3(5.1, 37, 3.5), TIVOLI)
	put(foot + Vector3.UP * 1.75, Vector3(6.6, 3.5, 6.6), TIVOLI)
	put(foot + Vector3.UP * 3.65, Vector3(6.9, 0.55, 6.9), MARBLE)
	put(foot + Vector3.UP * 4.4, Vector3(5.9, 1.1, 5.9), OCHRE, STONE, shape)
	put(foot + Vector3.UP * 19, Vector3(4.65, 28.5, 4.65), MARBLE, STONE, shape)
	put(foot + Vector3.UP * 32.7, Vector3(5, 0.5, 5), SHADE, STONE, shape)
	put(foot + Vector3.UP * 34.2, Vector3(5.5, 2.7, 5.5), TIVOLI, STONE, shape)
	for j in 12:
		var spin := Basis(Vector3.UP, j * TAU / 12)
		put(foot + spin.z * 2.7 + Vector3.UP * 34, Vector3(1.15, 2.5, 0.88), MARBLE, STONE, BALL, spin.rotated(spin.x, 0.44))
	for side: int in SIDES:
		disc(foot + Vector3(side * 2.55, 35.25, 2.85), 1.55, 0.8, MARBLE, STONE)
		disc(foot + Vector3(side * 2.55, 35.25, 3.3), 0.74, 0.2, SHADE, STONE)
	put(foot + Vector3.UP * 36.1, Vector3(6.9, 0.9, 6.9), MARBLE)
	put(Vector3(x, 52.6, 5.2), Vector3(5.9, 8.7, 1.45), MARBLE)

func _arch(base: Vector3, r: float, rise: float) -> void:
	var spring := base + Vector3.UP * rise
	put(base + Vector3.UP * rise * 0.5, Vector3(r * 2, rise, 0.4), RECESS)
	put(spring, Vector3(r, r, 0.4), RECESS, STONE, FAN)
	put(spring + Vector3.BACK * 0.45, Vector3(r, r, 1.3), TIVOLI, STONE, ARCH)
	put(spring + Vector3(0, r * 0.94, 0.78), Vector3(1.28, 1.72, 1.5), MARBLE)
	for side: int in SIDES:
		var jamb := spring + Vector3(side * r * 0.93, 0, 0.45)
		put(jamb - Vector3.UP * rise * 0.5, Vector3(r * 0.14, rise, 1.3), TIVOLI)
		put(jamb, Vector3(1.9, 0.6, 1.95), MARBLE)

func _portal(x: float, r: float, blessing := false) -> void:
	var base := Vector3(x, 4, 1.22)
	_arch(base, r, 9.1)
	for side: int in SIDES:
		var door := base + Vector3(side * r * 0.34, 4.4, 0.25)
		put(door, Vector3(r * 0.64, 8.8, 0.19), BRONZE, COPPER)
		for j in 4:
			put(door + Vector3(0, j * 2.1 - 3.15, 0.14), Vector3(r * 0.51, 1.7, 0.13), 0x382a23, COPPER)
		put(door + Vector3(-side * r * 0.22, -0.65, 0.3), Vector3.ONE * 0.38, GILT, COPPER, BALL)
	for j in range(-3, 4):
		var origin := base + Vector3(0, 9.1, 0.31)
		beam(origin, origin + Vector3.UP.rotated(Vector3.BACK, j * PI / 8) * r * 0.88, 0.16, BRONZE)
	var sill := Vector3(x, 21.3, 1.3)
	var span := r * 0.75
	_arch(sill, span, 7.5)
	for j in range(-1, 2):
		put(sill + Vector3(j * span * 0.51, 3.75, 0.28), Vector3(span * 0.45, 7.4, 0.14), 0x414345, GLASS)
	for side: int in SIDES:
		var stem := sill + Vector3(side * (span + 0.45), 0, 1.23)
		column(stem, 10.7, 1.36)
		put(stem + Vector3.UP * 10.4, Vector3(2.0, 0.62, 1.9), MARBLE)
	if blessing:
		put(sill + Vector3(0, 10.5, 1.7), Vector3(span + 1.6, 3.28, 1.35), MARBLE, STONE, ARCH)
	else:
		_pediment(sill + Vector3(0, 10.85, 1.6), span + 1.87, 2.2)
	var ledge := sill + Vector3(0, -0.08, 1.12)
	put(ledge, Vector3(r * 2.45, 0.95, 4.85), MARBLE)
	_rail(ledge + Vector3(0, 0.47, 2.06), r * 2.38, 2.1)
	if blessing:
		var banner := ledge + Vector3(0, -0.1, 2.56)
		put(banner, Vector3(7.5, 5.35, 0.35), BROCADE)
		for side: int in SIDES:
			put(banner + Vector3(side * 3.44, 0, 0.2), Vector3(0.21, 5.35, 0.12), GILT, COPPER)
		put(banner + Vector3(0, -2.57, 0.2), Vector3(7.5, 0.32, 0.12), GILT, COPPER)
		_arms(banner + Vector3.BACK * 0.25)
	put(Vector3(x, 37.6, 0.48), Vector3(6.4, 3.6, 1.2), TIVOLI)
	put(Vector3(x, 37.6, 1.13), Vector3(5.35, 2.7, 0.21), RECESS)

func _pediment(p: Vector3, half_width: float, height: float) -> void:
	var w := half_width * 0.053
	put(p + Vector3.FORWARD * 0.6, Vector3(half_width, height, 3.2), OCHRE, STONE, GABLE)
	put(p + Vector3.BACK * 1.1, Vector3(half_width * 2.06, w, 1.8), MARBLE)
	for side: int in SIDES:
		var eave := p + Vector3(side * half_width, 0, 1.02)
		var peak := p + Vector3(0, height, 1.02)
		beam(eave, peak, w * 1.35, SHADE, STONE)
		beam(eave + Vector3.UP * w * 0.58, peak + Vector3.UP * w * 0.58, w, MARBLE, STONE)

func _arms(center: Vector3) -> void:
	for side: int in SIDES:
		var key := Vector3(side * 1.35, 1.34, 0.12)
		beam(center - key, center + key, 0.32, GILT)
		disc(center - key, 1.23, 0.45, GILT)
		disc(center - key + Vector3.BACK * 0.28, 0.57, 0.18, BRONZE)
	put(center + Vector3(0, 0.7, 0.24), Vector3(1.96, 2.75, 1.2), MARBLE, STONE, BALL)
	put(center + Vector3(0, 0.18, 0.43), Vector3(2.28, 0.35, 1.47), GILT, COPPER, DRUM)

func _rail(base: Vector3, width: float, height: float) -> void:
	put(base + Vector3.UP * (height - 0.22), Vector3(width, 0.44, 1.17), MARBLE)
	var count := ceili(width / 1.17)
	for i in count:
		put(base + Vector3(width * ((i + 0.5) / count - 0.5), height * 0.45, 0), Vector3(0.52, height * 0.88, 0.62), TIVOLI)

func _saint(x: float, station: float) -> void:
	var p := Vector3(x, 61.2, 4.7)
	var side := 1 if station >= 0 else -1
	put(p + Vector3.DOWN * 1.3, Vector3(3.55, 2.8, 3.48), TIVOLI)
	put(p, Vector3(3.91, 0.52, 3.8), MARBLE)
	var shoulder := p + Vector3(side * 0.31, 5.6, 0)
	put(p + Vector3.UP * 3.8, Vector3(3.18, 6.9, 2.35), TIVOLI, STONE, BALL)
	for j in range(-2, 3):
		beam(p + Vector3(j * 0.68, 0.52, cos(j) * 0.68), shoulder + Vector3(j * 0.45, 0, 0.42), 0.73, MARBLE if j % 2 else TIVOLI, STONE)
	put(shoulder, Vector3(3.67, 2.2, 2.51), MARBLE, STONE, BALL)
	put(shoulder + Vector3(0, 1.58, 0.37), Vector3(1.77, 2.26, 1.83), MARBLE, STONE, BALL)
	for arm: int in SIDES:
		var elbow := shoulder + Vector3(arm * 1.86, -1.04, 0.51)
		var hand := elbow + Vector3(arm * (0.28 + cos(station * arm + 1)), 1.79 * sin(station + arm), 0.95)
		beam(shoulder, elbow, 1.32, TIVOLI, STONE)
		beam(elbow, hand, 0.78, MARBLE, STONE)
	if station == 0 or int(station) % 3 == 0:
		var staff := p + Vector3(side * 2.24, 0, 1.52)
		put(staff + Vector3.UP * 5.35, Vector3(0.41, 10.7, 0.41), TIVOLI)
		if station == 0:
			put(staff + Vector3.UP * 8.86, Vector3(4.6, 0.49, 0.49), MARBLE)

func _clock(side: int) -> void:
	_arch(Vector3(0, 48.5, 5.21), 5.5, 3.8)
	put(Vector3(0, 53.1, 5.9), Vector3(5.8, 6.2, 5.8), BRONZE, COPPER, SPIRE)
	put(Vector3(0, 50.1, 5.9), Vector3(6.2, 0.58, 6.2), GILT, COPPER, DRUM)
	put(Vector3(0, 49.6, 6), Vector3.ONE * 1.4, BRONZE, COPPER, BALL)
	var center := Vector3(0, 64.1, 4.8)
	for edge: int in SIDES:
		beam(center + Vector3(edge * 12.3, -4.8, 0), center + Vector3(0, 4.65, 0), 2.6, TIVOLI, STONE)
		disc(center + Vector3(edge * 9.9, -2.3, 0), 4.9, 3.25, MARBLE, STONE)
		disc(center + Vector3(edge * 9.9, -2.3, 1.64), 2.65, 0.36, OCHRE, STONE)
	disc(center, 15, 4.27, MARBLE, STONE)
	disc(center + Vector3.BACK * 2.2, 13, 0.86, GILT)
	disc(center + Vector3.BACK * 2.7, 11.84, 0.44, SEAM)
	disc(center + Vector3.BACK * 2.97, 8.62, 0.39, TIVOLI, STONE)
	for j in 12:
		var axis := Vector3.UP.rotated(Vector3.BACK, TAU * j / 12)
		beam(center + axis * 4.46 + Vector3.BACK * 3.1, center + axis * 5.69 + Vector3.BACK * 3.1, 0.43, GILT)
	var dial := center + Vector3.BACK * 3.42
	beam(dial, dial + Vector3(1.9, 3.88, 0), 0.46, RECESS)
	beam(dial, dial + Vector3(-3.1, side * 1.43, 0), 0.58, RECESS)
	put(center + Vector3.UP * 7.9, Vector3.ONE * 2.55, GILT, COPPER, BALL)

func _body(part: Node3D, width: float, depth: float, height: float) -> void:
	at(part)
	put(Vector3.UP * (height * 0.5 - 2), Vector3(width, height + 4, depth), OCHRE)
	put(Vector3.UP * 3, Vector3(width + 1, 6, depth + 1), SHADE)
	put(Vector3.UP * (height - 3), Vector3(width + 1.3, 1.4, depth + 1.3), SOFFIT)
	put(Vector3.UP * (height - 1.23), Vector3(width + 2.3, 2.2, depth + 2.3), TIVOLI)
	put(Vector3.UP * height, Vector3(width, 0.57, depth), LEAD, COPPER)

func _bays(width: float, count: int) -> void:
	var pitch := width / count
	for i in count:
		var x := (i + 0.5) * pitch - width * 0.5
		_arch(Vector3(x, 14, 0.27), pitch * 0.32, 15)
		put(Vector3(x, 13, 0.53), Vector3(pitch * 0.8, 1.55, 2), MARBLE)
		put(Vector3(x + pitch * 0.47, 23, 0.6), Vector3(2.4, 37, 2.4), TIVOLI)
	put(Vector3(0, 41, 0.84), Vector3(width, 1.5, 2.7), MARBLE)

func _apse(part: Node3D, yaw: float, radius: float, reach: float) -> void:
	part.rotation.y = yaw
	var center := reach - radius - 1.5
	var length := reach + center
	at(part, Vector3.FORWARD * (reach - length * 0.5))
	put(Vector3.UP * 21, Vector3(radius * 2, 50, length), OCHRE)
	put(Vector3.UP * 45.4, Vector3(radius * 2 + 2, 2.7, length + 0.4), MARBLE)
	put(Vector3.UP * 46.75, Vector3(radius, 8, length), LEAD, COPPER, GABLE)
	at(part, Vector3.BACK * center)
	put(Vector3.UP * 21, Vector3(2 * radius, 50, 2 * radius), OCHRE, STONE, _round)
	put(Vector3.UP * 45.4, Vector3(2 * radius + 2, 2.7, 2 * radius + 2), MARBLE, STONE, _round)
	put(Vector3.UP * 46.75, Vector3(radius, 7.7, radius), LEAD, COPPER, _shell)
	put(Vector3.UP * 54.45, Vector3(radius * 0.51, 0.65, radius * 0.51), SEAM, COPPER, DRUM)
	for i in 8:
		at(part, Vector3.BACK * center, (i - 3.5) * PI / 8)
		var p := Vector3(0, 13, radius)
		_arch(p, radius * 0.13, 16)
		put(p + Vector3(radius * 0.18, 10, -0.3), Vector3(2.7, 42, 2.7), TIVOLI, STONE, DRUM)

func _profiles() -> void:
	var drum := _meshes[DRUM].duplicate() as CylinderMesh
	drum.radial_segments = 64
	_round = _meshes.size()
	_meshes.append(drum)
	var arc := PackedVector2Array()
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 21:
		var p := _curve(row / 20.0)
		arc.append(p + Vector2(0.032, 0.01))
		for j in 96:
			skin.add_vertex(Vector3(0, p.y, p.x).rotated(Vector3.UP, TAU * j / 96))
			if row > 0:
				var a := (row - 1) * 96 + j
				var b := (row - 1) * 96 + (j + 1) % 96
				skin.add_index(a)
				skin.add_index(a + 96)
				skin.add_index(b)
				skin.add_index(b)
				skin.add_index(a + 96)
				skin.add_index(b + 96)
	skin.generate_normals()
	_shell = _meshes.size()
	_meshes.append(skin.commit())
	for i in 21:
		arc.append(_curve(1.0 - i / 20.0) - Vector2(0.022, 0.012))
	_rib = _meshes.size()
	_meshes.append(_extrude(arc))

func _curve(t: float) -> Vector2:
	var angle := MERIDIAN * t
	return Vector2(1.27 * cos(angle) - 0.27, sin(angle) / sin(MERIDIAN))

func _cupola(part: Node3D, foot: float, scale_factor: float) -> void:
	at(part, Vector3.UP * foot)
	var frame := _frame.scaled_local(Vector3.ONE * scale_factor)
	_frame = frame
	for course in [[2, 5, 94, TIVOLI], [5, 2, 91, SHADE], [6.8, 1.8, 93, MARBLE], [20.5, 26, 77, OCHRE], [32, 2, 89, SHADE], [33.8, 2, 91, MARBLE], [35.3, 1, 92, SOFFIT], [36.45, 1.5, 94, MARBLE], [39.4, 4.5, 82, TIVOLI], [42.4, 1.8, 86, MARBLE], [43.55, 0.65, 84, SEAM], [96.4, 2.5, 23, TIVOLI], [98, 1, 25, MARBLE], [104.6, 13, 16, SHADE], [111, 1.6, 23, MARBLE], [112.2, 1, 21, SEAM]]:
		put(Vector3.UP * course[0], Vector3(course[2], course[1], course[2]), course[3], STONE, _round)
	put(Vector3.UP * 43.72, Vector3(40, 53, 40), LEAD, COPPER, _shell)
	put(Vector3.UP * 112.6, Vector3(10, 5, 10), LEAD, COPPER, _shell)
	put(Vector3.UP * 118.1, Vector3.ONE * 5.1, GILT, COPPER, BALL)
	put(Vector3.UP * 124.3, Vector3(1.18, 10.5, 1.18), GILT, COPPER)
	put(Vector3.UP * 126.1, Vector3(6.83, 1.1, 1.12), GILT, COPPER)
	for i in RIBS:
		_frame.basis = frame.basis * Basis(Vector3.UP, (i + 0.5) * TAU / RIBS)
		put(Vector3(0, 19, 40.1), Vector3(7.15, 24.7, 5.1), TIVOLI)
		for side: int in SIDES:
			var p := Vector3(side * 1.87, 7.4, 42.9)
			put(p + Vector3.UP * 11.8, Vector3(2.86, 23.6, 2.86), MARBLE, STONE, DRUM)
			for h in [1.1, 22.7]:
				put(p + Vector3.UP * h, Vector3(3.58, 2.3, 3.58), TIVOLI)
		put(Vector3(0, 39.5, 41), Vector3(6.7, 4.4, 2.6), MARBLE)
		put(Vector3.UP * 43.72, Vector3(40, 53, 2.36), TIVOLI, STONE, _rib, Basis(Vector3.UP, -PI / 2))
		put(Vector3(0, 104.4, 9.1), Vector3(1.85, 12, 1.85), MARBLE, STONE, DRUM)
		_frame.basis = frame.basis * Basis(Vector3.UP, i * TAU / RIBS)
		var sill := Vector3(0, 10, 38.55)
		_arch(sill, 4.2, 11.8)
		put(sill + Vector3(0, 6, 0.33), Vector3(0.45, 12, 0.53), OCHRE)
		put(sill + Vector3(0, 0, 0.28), Vector3(9.2, 1.18, 2.3), MARBLE)
		if i % 2:
			_pediment(Vector3(0, 26, 39.4), 5.15, 2.8)
		else:
			put(Vector3(0, 25, 40), Vector3(5.2, 3.8, 1.51), MARBLE, STONE, ARCH)
		put(Vector3(0, 39.4, 41), Vector3(3.97, 2.51, 0.46), RECESS)
		put(Vector3.UP * 43.72, Vector3(39.12, 52.72, 0.51), SEAM, COPPER, _rib, Basis(Vector3.UP, -PI / 2))
		for t in [0.2, 0.53, 0.8]:
			var curve := _curve(t)
			var turn := Basis(Vector3.RIGHT, PI / 2 - atan(0.88 * tan(t * MERIDIAN)))
			var eye := Vector3(0, 43.72 + curve.y * 53, curve.x * 40)
			var diameter: float = 6.3 - 4.6 * t
			put(eye, Vector3(diameter, 2, diameter), TIVOLI, STONE, DRUM, turn)
			put(eye + turn.y, Vector3(diameter * 0.68, 0.4, diameter * 0.68), SEAM, STONE, DRUM, turn)
