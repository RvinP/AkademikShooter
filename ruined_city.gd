extends "res://masonry.gd"

const TRAVERTINE := 0xeee2ca
const LIMESTONE := 0xd7c6ab
const SHADE := 0x998876
const LEAD := 0x546365
const PLASTER := [0xd0a47e, 0xeecf9e, 0xd7a05f, 0xbc7554, 0xdda181, 0xe6c6a9, 0xbf8d69, 0xe1b875, 0xd28b60]
const ARM_SECTIONS := 14
const COLUMN_ROWS := [9.6, 4.1, -4.1, -9.6]
const AVENUES := 7

var _rng := RandomNumberGenerator.new()
var _house: ArrayMesh
var _smoke := QuadMesh.new()

func build(host: Node3D, stone: ShaderMaterial, windows: ShaderMaterial, blaze: ShaderMaterial) -> void:
	_rng.seed = 713
	_house = _palazzo()
	_house.surface_set_material(0, windows)
	_smoke.material = blaze
	for side: int in [-1, 1]:
		_colonnade(host, side)
		for row in AVENUES:
			_quarter(host, side, row)
	_wreckage(host, Vector3(-14, 0, -19), 0.34, true)
	_wreckage(host, Vector3(17, 0, -24), -0.61, true)
	for i in 28:
		var radius := _rng.randf_range(70, 288)
		var angle := TAU * (i + _rng.randf()) / 28.0
		_wreckage(host, Vector3(radius * cos(angle), 0, radius * sin(angle)), angle, false)
	finish(stone)

func _wreckage(host: Node3D, center: Vector3, yaw: float, lit: bool) -> void:
	var ruin := Node3D.new()
	host.add_child(ruin)
	ruin.position = center
	ruin.rotation.y = yaw
	at(ruin)
	var turn := Basis(Vector3.BACK, _rng.randf_range(1.43, 1.69))
	var shaft := Vector3(0, 0.81, -1.6)
	var length := _rng.randf_range(4.4, 8.6)
	put(shaft, Vector3(1.84, length, 1.84), LIMESTONE, STONE, DRUM, turn)
	var neck := shaft + turn.y * length * 0.5
	for j in 3:
		var width := 1.96 + j * 0.19
		put(neck + turn.y * j * 0.22, Vector3(width, 0.19, width), TRAVERTINE, STONE, DRUM, turn)
	put(neck + turn.y * 0.63, Vector3(2.62, 0.32, 2.62), SHADE, STONE, BOX, turn)
	for j in 64:
		var size := _rng.randf() ** 3 * 1.16 + 0.08
		var p := Vector3(_rng.randf_range(-6, 6), 0.11 * size, _rng.randf_range(-3, 3))
		var tilt := Basis.from_euler(Vector3(_rng.randf_range(-0.74, 0.74), _rng.randf() * PI, _rng.randf_range(-0.65, 0.65)))
		put(p, Vector3(1.27, 0.61, 0.84) * size, LIMESTONE if j % 3 else SHADE, STONE, BOX, tilt)
	var fire := Vector3(_rng.randf_range(-2.6, 2.6), -0.64, 0.53)
	_pyre(ruin, fire, _rng.randf_range(12, 24))
	if lit:
		var lamp := OmniLight3D.new()
		lamp.position = fire + Vector3.UP * 2.7
		lamp.light_color = Color("ff742b")
		lamp.light_energy = 4.1
		lamp.omni_range = 13.0
		ruin.add_child(lamp)

func _pyre(host: Node3D, base: Vector3, height: float) -> void:
	var plume := MeshInstance3D.new()
	plume.mesh = _smoke
	plume.scale = Vector3(height * 0.68, height, 1)
	plume.position = base + Vector3.UP * height * 0.5
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(plume)

func _oval(angle: float, setback: float) -> Vector3:
	return Vector3((365.0 + setback) * sin(angle), 0, -(319.0 + setback) * cos(angle))

func _section(host: Node3D, title: String, a: Vector3, b: Vector3) -> Node3D:
	var section := Node3D.new()
	section.name = title
	section.position = (a + b) * 0.5
	section.rotation.y = atan2(a.z - b.z, b.x - a.x)
	host.add_child(section)
	return section

func _colonnade(host: Node3D, side: int) -> void:
	var start := deg_to_rad(26.0) * side
	var step := deg_to_rad(138.0) * side / ARM_SECTIONS
	for i in ARM_SECTIONS:
		var angle := start + step * (i + 0.5)
		var a := _oval(angle - absf(step) * 0.5, 0)
		var b := _oval(angle + absf(step) * 0.5, 0)
		var portico := _section(host, "Colonnade_%d_%d" % [side, i], a, b)
		var width := a.distance_to(b)
		var gate := i == 0 or i == 6 or i == ARM_SECTIONS - 1
		at(portico, Vector3.UP * (i % 2) * 0.025)
		put(Vector3(0, -1.68, 0), Vector3(width + 2.7, 3.2, 27.7), SHADE)
		for j in 4:
			put(Vector3(0, j * 0.34 - 0.1, 0), Vector3(width + 2.7, 0.4, 27.8 - j * 1.25), LIMESTONE)
		put(Vector3(0, 17.95, 0), Vector3(width + 2.4, 0.8, 23.1), TRAVERTINE)
		put(Vector3(0, 19.25, 0), Vector3(width + 2.4, 1.8, 22.8), LIMESTONE)
		put(Vector3(0, 20.25, 0), Vector3(width + 2.4, 0.35, 23.6), SHADE)
		put(Vector3(0, 20.8, 0), Vector3(width + 2.5, 0.8, 24.7), TRAVERTINE)
		put(Vector3(0, 21.3, 0), Vector3(width + 2.5, 0.23, 24.0), LIMESTONE)
		put(Vector3(0, 22.91, 10.1), Vector3(width - 1.2, 0.38, 1.2), TRAVERTINE)
		for j in 8:
			var x := width * ((j + 0.5) / 8.0 - 0.5)
			for rank in COLUMN_ROWS.size():
				var z: float = COLUMN_ROWS[rank]
				var color := TRAVERTINE if rank == 0 else (LIMESTONE if rank == 3 else SHADE)
				put(Vector3(x, 1.52, z), Vector3(3.64, 0.81, 3.64), color)
				put(Vector3(x, 2.12, z), Vector3(3.21, 0.48, 3.21), color, STONE, DRUM)
				put(Vector3(x, 9.42, z), Vector3(2.55, 14.22, 2.55), color, STONE, DRUM)
				put(Vector3(x, 16.69, z), Vector3(3.23, 0.64, 3.23), color, STONE, DRUM)
				put(Vector3(x, 17.28, z), Vector3(3.82, 0.64, 3.82), color)
			put(Vector3(x, 19.24, 11.46), Vector3(1.13, 1.36, 0.35), TRAVERTINE)
			for k in 5:
				put(Vector3(x + (k - 2) * width / 40.0, 22.08, 10.1), Vector3(0.47, 1.38, 0.58), LIMESTONE)
			if j % 2 == 0:
				_saint(Vector3(x, 21.4, 10.1))
		if gate:
			_pediment(width * 0.37)

func _saint(p: Vector3) -> void:
	var gesture := _rng.randf_range(-0.75, 1.1)
	var side := 1 if _rng.randf() > 0.5 else -1
	put(p + Vector3.UP * 0.95, Vector3(2.48, 1.9, 2.35), LIMESTONE)
	put(p + Vector3.UP * 2.01, Vector3(2.76, 0.26, 2.58), TRAVERTINE)
	put(p + Vector3.UP * 3.53, Vector3(1.59, 2.81, 1.37), TRAVERTINE, STONE, DRUM)
	put(p + Vector3(0.18 * side, 5.35, 0), Vector3(1.97, 2.84, 1.47), TRAVERTINE, STONE, BALL)
	put(p + Vector3(0.31 * side, 6.96, 0.17), Vector3(1.08, 1.38, 1.16), TRAVERTINE, STONE, BALL)
	beam(p + Vector3(-side * 0.76, 2.25, 0.41), p + Vector3(side * 0.53, 5.95, 0.53), 0.55, LIMESTONE, STONE)
	var elbow := p + Vector3(1.35 * side, 5.36, 0.38)
	beam(p + Vector3.UP * 6.06, elbow, 0.72, TRAVERTINE, STONE)
	beam(elbow, elbow + Vector3(side * 0.69, gesture, 0.74), 0.5, TRAVERTINE, STONE)
	beam(p + Vector3.UP * 5.95, p + Vector3(-side, 4.43, 0.62), 0.72, TRAVERTINE, STONE)
	if gesture > 0.3:
		_cross(p + Vector3(1.94 * side, 2.2, 1.03), 6.5, LIMESTONE)

func _pediment(radius: float) -> void:
	for side: int in [-1, 1]:
		for offset: float in [0.0, 4.0]:
			put(Vector3(side * (radius - 2.2 - offset), 9.43, 13.11), Vector3(3.08, 16.65, 3.08), TRAVERTINE, STONE, DRUM)
			for y: float in [1.71, 17.11]:
				put(Vector3(side * (radius - 2.2 - offset), y, 13.11), Vector3(3.96, 1.19, 3.96), LIMESTONE)
		beam(Vector3(side * (radius + 0.4), 21.34, 15.58), Vector3(0, 26.5, 15.58), 0.86, TRAVERTINE, STONE)
	put(Vector3(0, -1.0, 13.12), Vector3(radius * 2, 4.32, 5.6), LIMESTONE)
	put(Vector3(0, 19.2, 13.2), Vector3(radius * 2, 3.05, 4.4), LIMESTONE)
	put(Vector3(0, 20.95, 13.2), Vector3(radius * 2.06, 0.83, 5.15), TRAVERTINE)
	put(Vector3(0, 21.32, 13.21), Vector3(radius, 5.19, 4.5), LIMESTONE, STONE, GABLE)
	disc(Vector3(0, 23.23, 15.57), 3.77, 0.51, TRAVERTINE, STONE)
	disc(Vector3(0, 23.23, 15.89), 2.98, 0.32, 0x9b723d)
	_cross(Vector3(0, 22.11, 16.13), 2.33, TRAVERTINE)

func _cross(p: Vector3, height: float, color: int) -> void:
	put(p + Vector3.UP * height * 0.5, Vector3(0.35, height, 0.35), color)
	put(p + Vector3.UP * height * 0.71, Vector3(height * 0.58, 0.35, 0.35), color)

func _quarter(host: Node3D, side: int, row: int) -> void:
	var setback := 47.0 + 46.0 * row
	var start := asin(155.0 / (365.0 + setback)) if row < 6 else 0.0
	var end := PI - asin(28.0 / (365.0 + setback))
	var blocks := 13 + 2 * row
	var step := (end - start) / blocks
	var landmark := (row * 7 + (1 if side > 0 else 0)) % blocks
	var a := _oval(start * side, setback)
	for i in blocks:
		var angle := start + step * (i + 1)
		var curve := 10.0 * sin(5.0 * angle) + 4.0 * sin(13.0 * angle + row)
		var b := _oval(angle * side, setback + curve)
		var kind := "Rione"
		if i == landmark:
			kind = "Cupola" if (row % 2 == 0) == (side > 0) else "Campanile"
		var block := _section(host, "%s_%d_%d_%d" % [kind, side, row, i], a if side > 0 else b, b if side > 0 else a)
		if kind == "Rione":
			if row == 0 and side == 1 and i == 3:
				block.name = "RelicHouse"
				_street(block, 36.0, row, false)
			else:
				_street(block, a.distance_to(b) - 6.5, row, (i + row * 3 + side * 2) % 5 == 0)
		else:
			at(block)
			if kind == "Cupola":
				_cupola(_rng.randf_range(42, 59))
			else:
				_campanile(_rng.randf_range(47, 63))
		a = b

func _street(block: Node3D, width: float, row: int, burning: bool) -> void:
	var houses := MultiMesh.new()
	houses.transform_format = MultiMesh.TRANSFORM_3D
	houses.use_colors = true
	houses.mesh = _house
	houses.instance_count = maxi(1, roundi(width / 26.0))
	var left := -width * 0.5
	var bounds := AABB()
	var unit := _house.get_aabb()
	for i in houses.instance_count:
		var right := width * 0.5 if i == houses.instance_count - 1 else width * ((i + 1.0) / houses.instance_count - 0.5) + _rng.randf_range(-3.2, 3.2)
		var height := _rng.randf_range(24, 43) + row * 2.9
		var size := Vector3(right - left - 0.85, height, _rng.randf_range(23, 36))
		var setback := _rng.randf_range(-3.0, 3.0) if houses.instance_count > 1 else 0.0
		var base := Vector3((left + right) * 0.5, -2.6, setback)
		var pose := Transform3D(Basis.from_scale(size), base)
		bounds = bounds.merge(pose * unit) if i else pose * unit
		houses.set_instance_transform(i, pose)
		var plaster: int = PLASTER[_rng.randi_range(0, PLASTER.size() - 1)]
		houses.set_instance_color(i, Color.hex((plaster << 8) | 255))
		if burning and i == houses.instance_count >> 1:
			_pyre(block, base + Vector3.UP * height * 0.81, height * 2.81)
		left = right
	houses.custom_aabb = bounds
	var street := MultiMeshInstance3D.new()
	street.multimesh = houses
	street.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.add_child(street)

func _palazzo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	_tier(st, Vector3(0.5, 0, 0.5), Vector3(0.5, 1, 0.5), 0)
	_tier(st, Vector3(0.5, 0.95, 0.5), Vector3(0.527, 0.99, 0.527), 1)
	_tier(st, Vector3(0.527, 0.99, 0.527), Vector3(0.527, 1.015, 0.527), 1)
	_tier(st, Vector3(0.527, 1.015, 0.527), Vector3(0.21, 1.14, 0), 2)
	for p: Vector3 in [Vector3(-0.29, 0, 0.17), Vector3(0.21, 0, -0.24)]:
		_tier(st, Vector3(0.037, 1.01, 0.036), Vector3(0.037, 1.16, 0.036), 1, p)
		_tier(st, Vector3(0.048, 1.16, 0.045), Vector3(0, 1.185, 0), 2, p)
	st.generate_normals()
	return st.commit()

func _tier(st: SurfaceTool, low: Vector3, high: Vector3, material: int, p := Vector3.ZERO) -> void:
	st.set_uv(Vector2(material, 0))
	var a := Vector3(-1, 1, 1)
	for i in 4:
		var b := Vector3(a.z, 1, -a.x)
		if a * high != b * high:
			st.add_vertex(p + a * low)
			st.add_vertex(p + a * high)
			st.add_vertex(p + b * high)
		st.add_vertex(p + a * low)
		st.add_vertex(p + b * high)
		st.add_vertex(p + b * low)
		a = b

func _chapel(height: float) -> void:
	put(Vector3.UP * (height * 0.5 - 1.5), Vector3(48, height + 3, 35), 0xc89268)
	put(Vector3.UP * height, Vector3(50, 1.6, 37), TRAVERTINE)
	put(Vector3.UP * (height + 0.78), Vector3(24.8, 5.4, 36.6), RED, STONE, GABLE)
	put(Vector3(0, height + 0.78, 18.5), Vector3(24.8, 5.4, 0.84), LIMESTONE, STONE, GABLE)
	for i in range(-2, 3):
		var x := i * 9.5
		put(Vector3(x, height - 11.5, 17.59), Vector3(4.6, 10.2, 0.38), 0x392f2a)
		put(Vector3(x, height - 6.4, 17.59), Vector3(2.3, 2.3, 0.38), 0x392f2a, STONE, FAN)
		put(Vector3(x, height - 6.4, 17.62), Vector3(2.64, 2.64, 0.73), TRAVERTINE, STONE, ARCH)
	for i in 6:
		put(Vector3((i - 2.5) * 9.25, height * 0.5, 17.57), Vector3(1.7, height, 1.47), LIMESTONE)

func _cupola(spring: float) -> void:
	var drum := spring - 14.0
	_chapel(drum)
	put(Vector3.UP * (drum + 7), Vector3(31, 14, 31), LIMESTONE, STONE, DRUM)
	for j in 12:
		var turn := Basis(Vector3.UP, j * TAU / 12.0)
		put(turn.z * 15.45 + Vector3.UP * (drum + 6.4), Vector3(3.3, 7.6, 0.44), 0x372c29, STONE, BOX, turn)
		put(turn.z * 15.45 + Vector3.UP * (drum + 10.2), Vector3(1.65, 1.65, 0.44), 0x372c29, STONE, FAN, turn)
		var rib := turn * Vector3(4, 0, 15.2)
		put(rib + Vector3.UP * (drum + 7), Vector3(1.7, 14, 1.7), TRAVERTINE, STONE, DRUM)
		var start := Vector3.UP * spring + rib
		for k in range(1, 6):
			var a := k * PI / 10.0
			var end := Vector3.UP * (spring + 18.3 * sin(a)) + rib * cos(a)
			beam(start, end, 0.72, 0xa39c89, STONE)
			start = end
	put(Vector3.UP * spring, Vector3(34, 1.86, 34), TRAVERTINE, STONE, DRUM)
	put(Vector3.UP * spring, Vector3(31.5, 36, 31.5), LEAD, STONE, BALL)
	put(Vector3.UP * (spring + 20), Vector3(5.9, 6.2, 5.9), TRAVERTINE, STONE, DRUM)
	put(Vector3.UP * (spring + 23), Vector3(7, 7, 7), LEAD, STONE, BALL)
	_cross(Vector3.UP * (spring + 26), 5, GOLD)

func _campanile(spring: float) -> void:
	_chapel(spring * 0.51)
	put(Vector3.UP * (spring * 0.5 - 1.5), Vector3(17, spring + 3, 17), 0xae6546, BRICK)
	put(Vector3.UP * (spring + 16), Vector3(7, 9.7, 7), 0x684730, COPPER, SPIRE)
	put(Vector3.UP * (spring + 19), Vector3(2.3, 4.6, 2.3), 0x684730, COPPER, DRUM)
	for j in 4:
		var turn := Basis(Vector3.UP, j * PI * 0.5)
		var pier := turn * Vector3(7.7, 0, 7.7)
		put(pier + Vector3.UP * (spring * 0.5), Vector3(2, spring, 2), 0xd39b75)
		for tier in 2:
			var base := Vector3.UP * (spring + tier * 11)
			for offset: float in [-7.4, 0.0, 7.4]:
				put(base + turn * Vector3(offset, 5.5, 7.4), Vector3(1.73, 11, 1.73), LIMESTONE)
			for offset: float in [-3.7, 3.7]:
				put(base + turn * Vector3(offset, 6.7, 7.4), Vector3(3.85, 3.84, 1.78), TRAVERTINE, STONE, ARCH, turn)
		put(turn.z * 8.51 + Vector3.UP * (spring - 9), Vector3(2.3, 9.4, 0.38), 0x473633, STONE, BOX, turn)
	for y: float in [spring * 0.51, spring - 16, spring, spring + 11, spring + 22]:
		put(Vector3.UP * y, Vector3(18.9, 1.5, 18.9), TRAVERTINE)
	put(Vector3.UP * (spring + 29), Vector3(23, 13, 23), RED, STONE, SPIRE)
	_cross(Vector3.UP * (spring + 35), 5.2, GOLD)
