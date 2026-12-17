extends RefCounted

class Pattern extends SurfaceTool:
	var vertices := 0

	func _init() -> void:
		begin(Mesh.PRIMITIVE_TRIANGLES)

	func stitch(width: int, closed: bool) -> void:
		var start := vertices - width * 2
		for i in (width if closed else width - 1):
			var a := start + i
			var b := start + (i + 1) % width
			add_index(a)
			add_index(a + width)
			add_index(b)
			add_index(b)
			add_index(a + width)
			add_index(b + width)

	func turn(profile: Array[Vector3], steps: int, axis := Basis.IDENTITY, teeth := 0.0) -> void:
		for row in profile.size():
			var band := profile[row]
			for i in steps:
				var angle := TAU * i / steps
				var radius := band.x
				if row == 2 and i % 4 == 0:
					radius += teeth
				var gold := 0.68 + 0.24 * cos(angle * 12.0)
				set_color(Color(0.46 * gold, 0.245 * gold, 0.085 * gold, band.z))
				add_vertex(axis * Vector3(radius * cos(angle), band.y, radius * sin(angle)))
			vertices += steps
			if row > 0:
				stitch(steps, true)

	func ring(radius: float, axis: Basis, teeth: float) -> void:
		turn([
			Vector3(radius - 0.12, 0, 0.04), Vector3(radius, 0.11, 0.94),
			Vector3(radius + 0.09, 0, 0.0), Vector3(radius, -0.11, 0.66),
			Vector3(radius - 0.12, 0, 0.04)
		], 96, axis, teeth)

	func finish() -> ArrayMesh:
		generate_normals()
		return commit()

static func bell() -> ArrayMesh:
	var brass := Pattern.new()
	brass.turn([
		Vector3(0.046, 0, 0), Vector3(0.046, -1.32, 0), Vector3(0.16, -1.38, 0.8),
		Vector3(0.14, -1.54, 0), Vector3(0.35, -1.63, 0), Vector3(0.36, -1.72, 0.8),
		Vector3(0.34, -1.78, 0), Vector3(0.39, -2.13, 0), Vector3(0.54, -2.32, 0),
		Vector3(0.55, -2.4, 0.65), Vector3(0.47, -2.42, 0), Vector3(0.27, -2.1, 0),
		Vector3(0.05, -2.08, 0), Vector3(0.05, -2.4, 0), Vector3(0.19, -2.57, 1),
		Vector3(0.14, -2.76, 1), Vector3(0.005, -3.08, 0.64)
	], 24)
	return brass.finish()

static func corona() -> ArrayMesh:
	var crown := Pattern.new()
	crown.ring(4.95, Basis(Vector3.RIGHT, PI/2), 0.75)
	return crown.finish()

static func orrery() -> ArrayMesh:
	var globe := Pattern.new()
	globe.turn([
		Vector3(0.01, 0.88, 0), Vector3(0.48, 0.66, 0.4), Vector3(0.67, 0.37, 1),
		Vector3(0.72, 0, 1), Vector3(0.67, -0.37, 1), Vector3(0.48, -0.66, 0.4),
		Vector3(0.01, -0.88, 0)
	], 24)
	globe.ring(1.09, Basis.IDENTITY, 0.09)
	globe.ring(1.49, Basis(Vector3.RIGHT, PI/2), 0.14)
	globe.ring(1.88, Basis(Vector3.BACK, 1.15), 0.36)
	return globe.finish()

static func wing() -> ArrayMesh:
	var silk := Pattern.new()
	for face: float in [-1.0, 1.0]:
		for i in 85:
			var arc := i / 84.0
			var angle := lerpf(-1.12, 0.61, arc)
			var fold := cos(TAU * arc * 14.0)
			var vein := pow(maxf(fold, 0.0), 3.0)
			var length := 5.8 + 5.6 * smoothstep(0.31, 0.72, arc) + 0.44 * vein
			length += 2.8 * (1.0 - smoothstep(0.0, 0.09, absf(arc - 0.08)))
			length -= 1.6 * (1.0 - smoothstep(0.0, 0.1, absf(arc - 0.44)))
			var edge := Vector2.from_angle(angle) * length
			var thickness := 0.06 * face * sin(arc * PI)
			for j in 37:
				var r := j / 36.0 if face > 0.0 else 1.0 - j / 36.0
				var p := edge * r
				var depth := sin(r * PI) * (0.25 * fold + 0.7 + thickness)
				var spot := minf(p.distance_to(Vector2(8.15, 2.35)), 1.36 * p.distance_to(Vector2(4.05, -2.35)))
				var iris := 1.0 - smoothstep(0.0, 0.42, absf(spot - 1.16))
				var sheen := (0.17 + 0.68 * r) * (1.0 - 0.84 * vein) * smoothstep(0.65, 1.76, spot)
				var glow := maxf(iris, 0.76 * vein * smoothstep(0.8, 0.94, r))
				silk.set_color(Color(0.17 * sheen, 0.22 * sheen, 0.16 * sheen, glow))
				silk.add_vertex(Vector3(p.x, p.y, depth))
			silk.vertices += 37
			if i > 0:
				silk.stitch(37, false)
	return silk.finish()
