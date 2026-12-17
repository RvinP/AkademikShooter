extends RefCounted

const Sweep = preload("res://garden_skin.gd")
const BARK = preload("res://garden_stem.gdshader")
const LEAF = preload("res://garden_leaf.gdshader")

var _stems := Sweep.new()
var _rng := RandomNumberGenerator.new()

func _spine(y: float) -> Vector3:
	return Vector3(17.4 + 3.4 * sin(y * 0.091), y, -16.0 - y * 0.5 + 2.8 * cos(y * 0.116))

func cascade(center: Vector3, rim: PackedVector3Array) -> void:
	var trails := RandomNumberGenerator.new()
	trails.seed = 1316
	for lip: Vector3 in rim:
		if lip.z < 0 or absf(lip.x) < 6.0:
			continue
		var root := center + lip
		var drop := trails.randf_range(3.0, 10.4)
		var drift := lip.normalized()
		for j in 3:
			var path := PackedVector3Array()
			var length := drop * trails.randf_range(0.52, 1.04)
			for i in 14:
				var t := i / 13.0
				var curl := sin(t * 9.0 + j * 2.6)
				var p := root + Vector3.DOWN * (t * length - 0.12)
				p += drift * (sin(PI * t) + 0.31 * curl - 0.28)
				p += drift.cross(Vector3.UP) * (curl * 0.42 + j * 0.31)
				path.append(p)
			_shoot(path, 0.49, 0.043, Color("416933").lerp(Color("aec846"), trails.randf()), 6)

func grow(host: Node3D) -> void:
	_rng.seed = 1976
	var greens := [Color("65a238"), Color("a0c53a"), Color("308456"), Color("cecf49")]
	for strand in 4:
		var path := PackedVector3Array()
		for i in 225:
			var y := -32.0 + i * 0.72
			var angle := y * 0.163 + 0.5 * sin(y * 0.13) + strand * TAU / 3.0
			var twist := (1.0 - i * 0.0036) * (1.88 if strand < 3 else 3.44)
			if strand == 3:
				angle = 0.292 * y
			path.append(_spine(y) + Vector3(cos(angle), 0, sin(angle)) * twist)
		_shoot(path, 2.18 if strand < 3 else 0.44, 0.13, greens[strand], 24)
	for i in 28:
		var y := -14.0 + i * 4.95
		var a := 2.4 * i + 0.22 * sin(y)
		var ray := Vector3(cos(a), 0, sin(a))
		var root := _spine(y)
		var neck := root + ray * 4.3 + Vector3.UP * 2.1
		var stalk := PackedVector3Array()
		for j in 10:
			var t := j / 9.0
			stalk.append(root.lerp(neck, t) + Vector3.UP * sin(PI * t) * 0.73)
		_shoot(stalk, 0.65, 0.19, Color("92ba39"), 10)
		var size := _rng.randf_range(10.2, 15.4) * (1.0 - smoothstep(74.0, 115.0, y) * 0.53)
		_leaf(host, neck, ray, size)
		if i % 2 == 0:
			_curl(stalk[6], ray.rotated(Vector3.UP, 0.92))
	_stems.show_on(host, BARK)

func _shoot(path: PackedVector3Array, base: float, tip: float, tint: Color, sides: int) -> void:
	var right := Vector3.RIGHT
	for j in path.size():
		var t := float(j) / (path.size() - 1)
		var axis := (path[mini(j + 1, path.size() - 1)] - path[maxi(j - 1, 0)]).normalized()
		var across := axis.cross(right).normalized()
		right = across.cross(axis)
		var radius := lerpf(base, tip, t)
		for i in sides:
			var a := TAU * i / sides
			var flute := cos(6 * a + t * 7.0)
			var radial := right * cos(a) + across * sin(a)
			var p := path[j] + radial * radius * (1.0 + 0.07 * flute)
			_stems.point(p, tint.darkened(0.13 - 0.13 * flute), Vector2(cos(a), sin(a)))
		if j > 0:
			_stems.join_rows(sides)
	_stems.cap(sides, path[-1], tint, true)

func _curl(root: Vector3, ray: Vector3) -> void:
	var path := PackedVector3Array()
	for i in 61:
		var t := i / 60.0
		var angle := 4.4 * PI * t
		var radius := 2.92 * pow(1.0 - t, 1.52)
		var along := 2.92 - radius * cos(angle)
		path.append(root + ray * along + Vector3.UP * (radius * sin(angle) - t) + ray.cross(Vector3.UP) * t)
	_shoot(path, 0.22, 0.018, Color("c3d84f"), 8)

func _leaf(host: Node3D, root: Vector3, ray: Vector3, size: float) -> void:
	const ROWS := 30
	const COLS := 17
	var blade := Sweep.new()
	var across := ray.cross(Vector3.UP).rotated(ray, _rng.randf_range(-0.77, 0.77))
	var rise := _rng.randf_range(-0.34, 0.43)
	var length := minf(size, (root.x - 4.5) / maxf(0.1, -minf(0.0, ray.x) + 0.52 * absf(across.x)))
	var tint := Color("228e57").lerp(Color("a6c72e"), _rng.randf())
	for j in ROWS:
		var t := float(j) / (ROWS - 1)
		var breadth := 0.002 + 0.425 * pow(sin(PI * (0.17 + 0.83 * t)), 0.76) * (1.0 - t * 0.18)
		for i in COLS:
			var u := i / 8.0 - 1.0
			var edge := absf(u)
			var lobe := sin(PI * edge) * exp(-12.0 * t) * 0.14
			var pleat := sin(t * TAU * 5.0 - edge * 3.0)
			var curl := 0.16 * sin(t * PI) + rise * t + breadth * edge * (0.32 - 0.42 * edge + 0.072 * pleat)
			var p := root + length * (ray * (t - lobe) + across * breadth * u + Vector3.UP * curl)
			assert(p.x > 4.0)
			blade.point(p, tint, Vector2(u, t))
		if j > 0:
			blade.join_rows(COLS, false)
	blade.show_on(host, LEAF)
