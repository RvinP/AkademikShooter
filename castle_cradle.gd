extends Node3D

class Flank:
	var side: float
	var ribs: Node3D
	var jaw: Node3D
	var hook: Node3D
	var arm: Node3D
	var palm: Node3D
	var scourge: Node3D

	func _init(spine: Node3D, suffix: String, sign_x: float) -> void:
		side = sign_x
		ribs = spine.get_node("Cage" + suffix)
		jaw = spine.get_node("Skull/Jaw" + suffix)
		hook = spine.get_node("Hook" + suffix)
		arm = spine.get_node("Cradle" + suffix)
		palm = arm.get_node("Palm" + suffix)
		scourge = spine.get_node("Scourge" + suffix)

	func flex(time: float, gape: float, spread: float, reach: float) -> void:
		var drag := sin(0.73 * time + side * 0.96)
		var twitch := sin(1.43 * time - side * 0.62)
		jaw.rotation = Vector3(0.068 * gape, side * 0.12 * gape, side * (0.32 * gape + 0.025 * twitch))
		ribs.rotation.y = side * (0.42 * spread - 0.031 + 0.016 * drag)
		arm.rotation.z = side * (0.12 * spread + 0.021 * twitch)
		palm.rotation = Vector3(0.044 * drag, side * 0.045, -side * (0.18 * spread + 0.045 * twitch))
		hook.rotation = Vector3(0.084 * drag - 0.1 * reach, side * 0.046 * twitch, side * 0.058 * drag)
		scourge.rotation = Vector3(0.045 * twitch - 0.078 * reach, -side * 0.077 * drag, side * 0.055 * twitch)

var _spine: Node3D
var _skull: Node3D
var _heart: Node3D
var _flanks: Array[Flank]
var _skin := ShaderMaterial.new()

func _init() -> void:
	var body := preload("res://castle_cradle.glb").instantiate()
	add_child(body)
	_spine = body.get_node("Cradle/Husk/Spine")
	_skull = _spine.get_node("Skull")
	_heart = _spine.get_node("Furnace")
	_flanks = [Flank.new(_spine, "West", -1.0), Flank.new(_spine, "East", 1.0)]
	_skin.shader = preload("res://castle_cradle.gdshader")
	_skin.set_shader_parameter("grain", preload("res://siege_patina.png"))
	for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		part.material_override = _skin
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func pose(time: float, viewer: Vector3) -> void:
	var breath := sin(0.91 * time + 0.28 * sin(1.6 * time))
	var sway := sin(0.49 * time)
	_spine.rotation = Vector3(0.012 * breath, 0.045 * sway, 0.026 * sin(0.61 * time))
	var target := _spine.to_local(viewer) - _skull.position
	var near := 1.0 - smoothstep(34.0, 115.0, target.length())
	var yaw := atan2(target.x, maxf(4.0, target.z))
	var pitch := -atan2(target.y, Vector2(target.x, target.z).length())
	_skull.rotation = Vector3(
		clampf(pitch * 0.72, -0.34, 0.43) + 0.039 * breath,
		clampf(yaw, -0.73, 0.73) + 0.038 * sway,
		-0.13 + 0.12 * sin(0.68 * time + 0.4) + 0.22 * near
	)
	var beat := smoothstep(0.18, 1.0, sin(3.63 * time))
	var spread := smoothstep(-0.88, 0.91, breath + 0.49 * near)
	var gape := 0.09 + 0.62 * spread + 0.34 * near + 0.12 * beat
	_heart.scale = Vector3(1.0 + 0.12 * beat, 1.0 - 0.075 * beat, 1.0 + 0.095 * beat)
	_skin.set_shader_parameter("furnace", _heart.global_position)
	_skin.set_shader_parameter("beat", beat)
	for flank in _flanks:
		flank.flex(time, gape, spread, near)
