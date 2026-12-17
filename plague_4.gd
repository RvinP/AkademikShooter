extends Node3D

const TITLE := "Zaćmienie"
const TIP := "Zejdź w bok z linii błyskawic."
const X := [-1.6, 1.35, -1.15, 1.3, -1.5, 0.0, 1.55, -1.45, 0.0]
const FIRST := 0.95
const STEP := 0.15
const REACH := 2.45
const LIVE := 0.18

var _charge := ShaderMaterial.new()

func _point(i: int) -> Vector3:
	return Vector3(X[i], 0, -10 + 2 * i)

func _ready() -> void:
	var strip := PlaneMesh.new()
	strip.subdivide_depth = 47
	var arcs := MultiMesh.new()
	arcs.transform_format = MultiMesh.TRANSFORM_3D
	arcs.use_custom_data = true
	arcs.mesh = strip
	arcs.instance_count = 4 * X.size() - 1
	arcs.custom_aabb = AABB(Vector3(-12, -2, -16), Vector3(24, 42, 28))
	for i in X.size():
		var point := _point(i)
		var span := _point(i + 1) - point if i + 1 < X.size() else Vector3.ZERO
		for branch in (4 if i + 1 < X.size() else 3):
			var index := 4 * i + branch
			arcs.set_instance_transform(index, Transform3D(Basis.IDENTITY, point))
			arcs.set_instance_custom_data(index, Color(0.5 + span.x / 8.0, span.z / 4.0, (FIRST + STEP * i) / 3.0))
	_charge.shader = preload("res://plague_4.gdshader")
	_charge.set_shader_parameter("live", LIVE)
	var current := MultiMeshInstance3D.new()
	current.multimesh = arcs
	current.material_override = _charge
	current.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(current)

func advance(game, before: float, age: float) -> void:
	_charge.set_shader_parameter("age", age)
	var feet := to_local(game.player.position)
	feet.y = 0
	var exposed := false
	for i in X.size():
		var strike := FIRST + STEP * i
		if age < strike:
			break
		if before >= strike + LIVE:
			continue
		var point := _point(i)
		if before < strike:
			game.scar(point, REACH)
			if i == 1 or i == 5:
				var hit := to_global(point)
				hit.y = game.ground.height_at(hit)
				game.surge = 1.0
				game.basilica.smite(hit)
		if age < strike + LIVE and feet.distance_squared_to(point) <= REACH * REACH:
			exposed = true
	if exposed:
		game._hurt(30)
