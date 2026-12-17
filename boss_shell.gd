extends SurfaceTool

const Figure = preload("res://figure.gd")
const BONE := 0xd7bfa1
const SCALE := 0x544039
const IRON := 0x544b40
const BRONZE := 0xaa7542

static var _finish: ShaderMaterial
static var _globe := SphereMesh.new()
var _count := 0

func _init() -> void:
	if not _finish:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.13
		noise.fractal_octaves = 4
		var grain := noise.get_seamless_image(256, 256)
		grain.generate_mipmaps()
		_finish = ShaderMaterial.new()
		_finish.shader = preload("res://boss_shell.gdshader")
		_finish.set_shader_parameter("grain", ImageTexture.create_from_image(grain))
	begin(Mesh.PRIMITIVE_TRIANGLES)
	set_material(_finish)

static func dress(figure: Figure, tint: Color) -> Skeleton3D:
	for mesh: MeshInstance3D in figure.visual.find_children("*", "MeshInstance3D"):
		var skin: BaseMaterial3D = mesh.get_active_material(0).duplicate()
		skin.albedo_color = tint
		if Figure.hero:
			skin.normal_scale = 1.16
			skin.metallic = 0.08
		mesh.material_override = skin
	return figure.visual.find_children("*", "Skeleton3D")[0]

static func attach(rig: Skeleton3D, id: int) -> BoneAttachment3D:
	var joint := BoneAttachment3D.new()
	rig.add_child(joint)
	joint.bone_idx = id
	return joint

func iris(eye: MeshInstance3D, tint: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://boss_iris.gdshader")
	material.set_shader_parameter("grain", _finish.get_shader_parameter("grain"))
	material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	eye.mesh = _globe
	eye.material_override = material
	return material

func curve(root: Vector3, bend: Vector3, tip: Vector3, width: float, color: int, end := 0.0, metal := 0.0) -> void:
	var axis := tip - root
	var path := PackedVector2Array([Vector2.ZERO])
	for i in 12:
		var t := i / 11.0
		var r := lerpf(width, end, t) * (1.0 + 0.16 * sin(PI * t))
		if metal == 0.0:
			r *= 1.0 + 0.056 * cos(t * 27.0)
		path.append(Vector2(t, r))
	if end > 0.0:
		path.append(Vector2(1.0, 0.0))
	profile(root, axis, path, color, metal, 12, bend - (root + tip) * 0.5)

func profile(root: Vector3, axis: Vector3, path: PackedVector2Array, tint: int, metal := 1.0, sides := 40, bow := Vector3.ZERO) -> void:
	var frame := Basis(Quaternion(Vector3.UP, axis.normalized()))
	var pigment := Color.hex((tint << 8) | 255)
	pigment.a = metal
	var offset := fposmod(root.dot(Vector3(2.84, 0.69, 3.71)), 1.0)
	for i in path.size():
		var incoming := (path[i] - path[maxi(i - 1, 0)]).normalized()
		var outgoing := (path[mini(i + 1, path.size() - 1)] - path[i]).normalized()
		set_uv2(Vector2(incoming.y - outgoing.y, offset))
		var f := float(i) / (path.size() - 1)
		var t := path[i].x
		var center := root + axis * t + bow * (4.0 * t * (1.0 - t))
		assert(center.is_finite())
		for j in sides + 1:
			var u := float(j) / sides
			var radial := frame.x * cos(TAU * u) + frame.z * sin(TAU * u)
			var flute := 1.0 + (1.0 - metal) * 0.085 * sin(3.0 * TAU * u + f * 2.0)
			set_uv(Vector2(u, f))
			set_color(pigment)
			add_vertex(center + radial * path[i].y * flute)
			_count += 1
			if i and j:
				var k := _count - 1
				if path[i - 1].y > 0.0:
					add_index(k - sides - 2)
					add_index(k - sides - 1)
					add_index(k - 1)
				if path[i].y > 0.0:
					add_index(k - 1)
					add_index(k - sides - 1)
					add_index(k)

func fit(host: Node3D) -> void:
	generate_normals()
	var surface := MeshInstance3D.new()
	surface.mesh = commit()
	host.add_child(surface)

func jaws(rig: Skeleton3D, widow: bool) -> void:
	for s: int in [-1, 1]:
		var cheek := Vector3(s * 0.099, 0.068, 0.089)
		curve(cheek, Vector3(s * 0.11, 0.135, 0.109), Vector3(s * 0.008, 0.12, 0.143), 0.044, SCALE, 0.012)
		curve(cheek, Vector3(s * 0.083, 0.002, 0.167), Vector3(s * 0.022, -0.048, 0.154), 0.035, BONE)
		for i in (3 if widow else 1):
			var base := Vector3(s * 0.083, 0.127 - 0.025 * i, 0.03)
			var crest := Vector3(s * (0.18 + i * 0.041), 0.23 - 0.043 * i, -0.014)
			curve(base, crest, crest + Vector3(s * 0.023, 0.117 - i * 0.019, -0.119), 0.053 - i * 0.009, SCALE)
	fit(attach(rig, rig.find_bone("Head")))
