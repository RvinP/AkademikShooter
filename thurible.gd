extends Node3D

const Cast = preload("res://thurible_cast.gd")
const SCALE := 0.0005

var _rifle: MeshInstance3D
var _bolt: MeshInstance3D
var _needle: MeshInstance3D
var _flash: MeshInstance3D
var _finish := ShaderMaterial.new()
var _fire := ShaderMaterial.new()

func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.095
	noise.fractal_octaves = 4
	var grain := noise.get_seamless_image(128, 128)
	grain.generate_mipmaps()
	_finish.shader = preload("res://thurible_metal.gdshader")
	_finish.set_shader_parameter("grain", ImageTexture.create_from_image(grain))
	_rifle = _mount(self, Cast.new().rifle(), _finish)
	_bolt = _mount(_rifle, Cast.new().bolt(), _finish)
	_needle = _mount(_rifle, Cast.new().needle(), _finish)
	_fire.shader = preload("res://thurible_flash.gdshader")
	var card := QuadMesh.new()
	card.size = Vector2(2, 2)
	_flash = _mount(self, card, _fire)
	_flash.hide()
	_rifle.hide()

func _mount(socket: Node3D, mesh: Mesh, finish: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = finish
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	socket.add_child(part)
	return part

func pose(age: float, stride: float, walking: bool, kick: float, heat: float, draw: float) -> void:
	_rifle.visible = draw > 0.0
	_flash.visible = draw > 0.0 and kick > 0.32
	if not _rifle.visible:
		return
	var lower := 1.0 - smoothstep(0.0, 1.0, draw)
	var sway := sin(stride) if walking else 0.0
	var step := sin(2.0 * stride) if walking else 0.0
	var breath := sin(age * 1.9)
	var recoil := smoothstep(0.0, 0.84, kick)
	var lift := Vector3(245 + 10*sway + 43*lower, -204 + 6*step + 2.5*breath - 320*lower, -332 + 31*recoil)
	var turn := Vector3(0.03 + 0.046*recoil + 0.004*breath - 0.45*lower, 0.181 - 0.012*sway - 0.014*recoil, -0.068 - 0.027*sway - 0.041*recoil + 0.52*lower)
	_rifle.transform = Transform3D(Basis.from_euler(turn).scaled(Vector3.ONE*SCALE), lift*SCALE)
	_bolt.position.z = 78.0 * smoothstep(0.0, 0.72, kick) * (1.0 - smoothstep(0.74, 1.0, kick))
	var pressure := 2.08 - heat*4.16 - kick*(0.14 + 0.09*sin(age*107.0))
	_needle.transform = Cast.DIAL.rotated_local(Vector3.BACK, pressure)
	_finish.set_shader_parameter("heat", heat)
	_finish.set_shader_parameter("blast", smoothstep(0.55, 0.94, kick))
	if _flash.visible:
		_flash.position = (_rifle.transform * Cast.MUZZLE) * 0.91
		var radius := -_flash.position.z * 0.4
		_flash.scale = Vector3.ONE * radius
		_fire.set_shader_parameter("target", -Vector2(_flash.position.x, _flash.position.y) / radius)
		_fire.set_shader_parameter("kick", kick)
		_fire.set_shader_parameter("turn", age * 29.0)
