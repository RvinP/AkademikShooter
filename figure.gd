extends CharacterBody3D

enum { PORTER, CLEANER, REGULAR, STUDENT, DEAN }
const CAST = [
	{ id = "porter", label = "Portier", height = 1.79, speed = 1.05 },
	{ id = "cleaner", label = "Woźna", height = 1.63, speed = 1.24 },
	{ id = "regular", label = "Bywalec", height = 1.74, speed = 0.91 },
	{ id = "student", label = "Student", height = 1.86, speed = 1.65 },
	{ id = "dean", label = "Dziekan", height = 1.94, speed = 1.95 },
]

const CAST_LAYER := 1 << 17
static var hero := not OS.get_cmdline_user_args().has("--local")

var identity: int
var height: float
var stun := 0.0
var attack_delay := 0.0
var turn := 0.0
var shadow := MeshInstance3D.new()
var visual: Node3D
var animation: AnimationPlayer
var is_preview: bool

func _init(index: int, preview := false) -> void:
	identity = index
	height = CAST[index].height
	collision_layer = 0 if preview else 2
	collision_mask = 1
	motion_mode = MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.49, height, 0.4)
	shape.position.y = height / 2.0
	add_child(shape)
	is_preview = preview
	load_visual()
	_add_shadow()

func load_visual() -> void:
	if visual:
		visual.free()
	var scene: PackedScene = load("res://%s/%s.glb" % ["hero" if hero else "models", CAST[identity].id])
	visual = scene.instantiate()
	add_child(visual)
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D"):
		mesh.layers = CAST_LAYER
	animation = visual.find_children("*", "AnimationPlayer")[0]
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var loops := AnimationLibrary.new()
	for clip in [&"idle", &"walk", &"stun"]:
		assert(animation.has_animation(clip), "%s: missing %s" % [scene.resource_path, clip])
		var motion := animation.get_animation(clip)
		if motion.loop_mode == Animation.LOOP_NONE:
			motion = motion.duplicate()
			motion.loop_mode = Animation.LOOP_LINEAR
		loops.add_animation(clip, motion)
	animation.remove_animation_library(&"")
	animation.add_animation_library(&"", loops)

func _add_shadow() -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.01, 0.014, 0.02, 0.86), Color(0.01, 0.014, 0.02, 0)])
	var fade := GradientTexture2D.new()
	fade.gradient = gradient
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1, 0.5)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = fade
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.mesh = PlaneMesh.new()
	shadow.mesh.size = Vector2(0.91, 0.55)
	shadow.position.y = 0.012
	shadow.material_override = mat
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)

func compare(neutral: bool, contact: bool) -> void:
	shadow.visible = contact
	for instance: MeshInstance3D in visual.find_children("*", "MeshInstance3D"):
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if contact else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in instance.mesh.get_surface_count():
			var key := "original_%d" % i
			if neutral and not instance.has_meta(key):
				instance.set_meta(key, instance.get_active_material(i))
				var material: BaseMaterial3D = instance.get_active_material(i).duplicate()
				material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				instance.set_surface_override_material(i, material)
			elif not neutral and instance.has_meta(key):
				instance.set_surface_override_material(i, instance.get_meta(key))
				instance.remove_meta(key)

func pose(delta: float, viewer: Vector3, moving: bool) -> void:
	if is_preview or stun <= 0:
		var direction := get_real_velocity() if moving and not is_preview else viewer - global_position
		var yaw := atan2(direction.x, direction.z)
		if is_preview:
			visual.rotation.y = yaw + turn
		elif delta == 0:
			visual.rotation.y = yaw
		else:
			visual.rotation.y = rotate_toward(visual.rotation.y, yaw, delta * 8.0)
	var clip := &"stun" if stun > 0 else (&"walk" if moving else &"idle")
	if animation.current_animation != clip:
		animation.play(clip, 0.12)
	animation.advance(delta)
