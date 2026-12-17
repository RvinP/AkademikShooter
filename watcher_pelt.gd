extends RefCounted

const Flint := preload("res://clan_flint.gd")
const Tissue := preload("res://worm_tissue.gd")
static var _axe: ArrayMesh
static var _grain: ImageTexture

static func grain() -> ImageTexture:
	if not _grain:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.067
		noise.fractal_octaves = 3
		var image := noise.get_seamless_image(256, 256)
		image.generate_mipmaps()
		_grain = ImageTexture.create_from_image(image)
	return _grain

static func dress(seed: float, clan: int) -> ShaderMaterial:
	var hide := ShaderMaterial.new()
	hide.shader = preload("res://watcher_hide.gdshader")
	hide.set_shader_parameter("mottling", grain())
	hide.set_shader_parameter("seed", seed)
	hide.set_shader_parameter("clan", float(clan))
	return hide

static func equip_axe(rig: Skeleton3D, hand: int, hide: ShaderMaterial) -> void:
	if not _axe:
		var haft := Tissue.new()
		haft.grow([Vector4(0,0,-0.41,0.011),Vector4(0,0,-0.35,0.025),Vector4(0,0,0.12,0.019),Vector4(0,0,0.53,0.027),Vector4(0,0,0.62,0.01)],Color("341b10"),Color("956035"),1,8)
		for i in 7:
			var z := -0.26 + 0.024 * i
			haft.grow([Vector4(0,0,z,0.024),Vector4(0,0,z+0.009,0.025),Vector4(0,0,z+0.022,0.021)],Color("462617"),Color("ac8050"),1,8)
		_axe = haft.finish()
		_axe.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Flint.new().build().surface_get_arrays(0))
	var grip := BoneAttachment3D.new()
	rig.add_child(grip)
	grip.bone_name = rig.get_bone_name(hand)
	var axe := MeshInstance3D.new()
	axe.mesh = _axe
	axe.material_override = hide
	axe.position = Vector3(0,-0.086,0.18)
	grip.add_child(axe)
