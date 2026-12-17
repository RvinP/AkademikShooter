extends RefCounted

const LINEN := 9
const TISSUE := 10
const EMERGENCY := 11
const BLOOD := 12
const RUPTURE := 13
const SHROUD := 14

static func _patch(st: SurfaceTool, points: PackedVector3Array, columns: int, kind: int, color: Color, closed := false, reversible := false) -> void:
	const FACE := [0, 1, 2, 1, 3, 2]
	const BACK := [0, 2, 1, 1, 2, 3]
	var rows := points.size() / columns
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for i in points.size():
		var x := i % columns
		var left := i - 1 if x > 0 else (i + columns - 1 if closed else i)
		var right := i + 1 if x < columns - 1 else (i - columns + 1 if closed else i)
		var u := points[right] - points[left]
		var v := points[i + columns if i < points.size() - columns else i] - points[i - columns if i >= columns else i]
		normals[i] = v.cross(u).normalized()
	for row in rows - 1:
		for col in (columns if closed else columns - 1):
			var a := row * columns + col
			var b := row * columns + (col + 1) % columns
			for back in (2 if reversible else 1):
				for corner: int in (BACK if back else FACE):
					var i := (b if corner % 2 else a) + (columns if corner >= 2 else 0)
					color.a = float(i % columns) / (columns - 1)
					st.set_color(color)
					st.set_uv2(Vector2(kind, float(i / columns) / (rows - 1)))
					st.set_normal(-normals[i] if back else normals[i])
					st.add_vertex(points[i])

static func curtain(st: SurfaceTool, top: Vector3, width: float, drop: float, yaw := 0.0) -> void:
	var cloth := PackedVector3Array()
	var turn := Basis(Vector3.UP, yaw)
	var folds := ceili(width / 0.24)
	var steps := folds * 6
	for row in 9:
		var v := row / 8.0
		for col in steps + 1:
			var u := float(col) / steps
			var fold := u * TAU * folds + v * sin(u * 18.0)
			var hem := 0.06 * sin(13 * u) + 0.035 * sin(29 * u) + 0.085 * sin(fold * 0.7)
			var tear := 0.28 if col % 17 == 4 else 0.0
			var y := -v * drop + v * v * hem + (tear if row == 8 else 0.0)
			var z := (0.045 + 0.024 * v) * sin(fold) + 0.09 * v * sin(v * 4 + u * 7)
			cloth.append(top + turn * Vector3((u - 0.5) * width, y, z))
	_patch(st, cloth, steps + 1, LINEN, Color("d6c9aa"), false, true)

static func shroud(st: SurfaceTool, mattress: Vector3) -> void:
	var cloth := PackedVector3Array()
	for row in 21:
		var v := (row - 10) * 0.1
		for col in 37:
			var x := (col - 18) * 0.054
			var z := v * (0.66 - 0.19 * absf(v))
			var skull := 0.306 * exp(-48.0 * pow(x - 0.738, 2) - 42.0 * z * z)
			var chest := 0.328 * exp(-7.3 * pow(x - 0.29, 2) - 13.0 * z * z)
			var legs := 0.18 * exp(-4.3 * pow(x + 0.4, 2) - 38.0 * pow(absf(z) - 0.092, 2))
			var feet := 0.177 * exp(-89.0 * pow(x + 0.845, 2) - 68.0 * pow(absf(z) - 0.086, 2))
			var crease := sin(39 * x + 7 * v) * sin(19 * x - 5 * v)
			var drape := smoothstep(0.73, 1.0, absf(v))
			var y := 0.021 + skull + chest + legs + feet + 0.019 * crease - drape * (0.285 + 0.105 * sin(9 * x + v))
			cloth.append(mattress + Vector3(x, y, z + drape * crease * 0.021))
	_patch(st, cloth, 37, SHROUD, Color("bfb9a6"))

static func rupture(st: SurfaceTool, center: Vector3, yaw: float, scale: float) -> void:
	var turn := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale)
	var tissue := PackedVector3Array()
	for ring: Vector2 in [Vector2(0.001, 0.028), Vector2(0.15, 0.11), Vector2(0.24, 0.29), Vector2(0.38, 0.24), Vector2(0.46, 0.087), Vector2(0.6, 0.14), Vector2(0.76, 0.002)]:
		for i in 36:
			var a := TAU * i / 36
			var radius := ring.x * (1.0 + 0.14 * sin(a * 3) + 0.17 * cos(a * 7) + 0.081 * sin(a * 16))
			var depth := ring.y * (1.0 + 0.19 * sin(11 * a + ring.x * 7))
			tissue.append(center + turn * Vector3(cos(a) * radius * 1.18, sin(a) * radius * 0.89, depth))
	_patch(st, tissue, 36, RUPTURE, Color("a9342b"), true)
	for i in 13:
		var a := i * TAU / 13 + sin(i * 7.3) * 0.16
		var direction := Vector3(cos(a), sin(a), 0)
		var across := Vector3(-direction.y, direction.x, 0)
		var length := 0.74 + 0.77 * absf(cos(i * 4.8))
		var tendon := PackedVector3Array()
		for step in 13:
			var t := step / 12.0
			var bend := (0.06 + t * 0.12) * sin(t * 11 + i * 1.9)
			var radius := (0.082 + 0.032 * sin(i * 11 + t * 15)) * (1.02 - t)
			var p := direction * (0.26 + length * t) + across * bend
			p.z = 0.21 * exp(-6 * t) + radius * 0.65 + 0.006
			for j in 7:
				var angle := j * TAU / 7
				var offset := (across * cos(angle) + Vector3.FORWARD * sin(angle)) * radius
				tendon.append(center + turn * (p + offset))
		_patch(st, tendon, 7, TISSUE, Color("d87c61") if i % 3 == 0 else Color("8f211f"), true)

static func spill(st: SurfaceTool, center: Vector3, yaw: float, size: Vector2) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var edge := PackedVector3Array()
	for i in 48:
		var a := i * TAU / 48
		var radius := 0.94 + 0.09 * sin(a * 3) + 0.12 * sin(a * 7) + 0.065 * sin(a * 19)
		edge.append(center + turn * Vector3(cos(a) * size.x, 0, sin(a) * size.y) * radius)
	st.set_normal(Vector3.UP)
	st.set_color(Color("8b090e"))
	for i in edge.size():
		st.set_uv2(Vector2(BLOOD, 0))
		st.add_vertex(center)
		st.set_uv2(Vector2(BLOOD, 1))
		st.add_vertex(edge[i - 1])
		st.add_vertex(edge[i])
