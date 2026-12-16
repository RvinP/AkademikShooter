extends Node3D

const Figure = preload("res://figure.gd")
const SECTIONS = [
	{ label = "Optyka", color = Color("31dbc3") },
	{ label = "Robotyka", color = Color("ffc246") },
	{ label = "Akustyka", color = Color("ed69ad") },
]

signal cast(origin: Vector3, color: Color)
signal landed

var section: Dictionary
var members: Array[Figure] = []
var remaining := 3
var delay: float
var drop := 0.0
var active := 0

func _init(index: int) -> void:
	section = SECTIONS[index]
	delay = 2.4 + index * 1.8
	var fabric := StandardMaterial3D.new()
	fabric.albedo_color = section.color
	fabric.emission_enabled = true
	fabric.emission = section.color * 0.4
	var sash := BoxMesh.new()
	sash.size = Vector3(0.52, 0.1, 0.44)
	sash.material = fabric
	for sign_x in [-1, 1]:
		var member := Figure.new(Figure.STUDENT)
		member.position = Vector3(sign_x * 2.2, 0, 0.64)
		add_child(member)
		members.append(member)
		var stripe := MeshInstance3D.new()
		stripe.mesh = sash
		stripe.position.y = 1.29
		stripe.rotation.z = sign_x * 0.66
		member.add_child(stripe)
	var banner := Label3D.new()
	banner.name = "Banner"
	banner.text = section.label.to_upper()
	banner.font_size = 66
	banner.pixel_size = 0.005
	banner.modulate = section.color
	banner.position = Vector3(0, 1.6, 1.75)
	add_child(banner)

func advance(delta: float, viewer: Vector3) -> void:
	if remaining == 0:
		_fall(delta)
		return
	for actor in members:
		actor.stun = maxf(0, actor.stun - delta)
		actor.pose(delta, viewer, false)
	delay -= delta
	if delay <= 0:
		var source := members[active]
		if source.stun == 0:
			cast.emit(source.global_position + Vector3.UP * 1.66, section.color)
		active = 1 - active
		delay = 5.4

func _fall(delta: float) -> void:
	if drop >= 1:
		return
	drop = minf(1, drop + delta / 1.1)
	var floor_piece := get_parent_node_3d()
	floor_piece.position.y = lerpf(4, 0.38, drop * drop)
	floor_piece.rotation.z = 0.095 * sin(drop * PI)
	for actor in members:
		actor.collision_layer = 0
		actor.position.y = sin(drop * PI) * 0.62
		actor.rotation.z = signf(actor.position.x) * drop * PI * 0.5
	if drop == 1:
		$Banner.hide()
		landed.emit()
