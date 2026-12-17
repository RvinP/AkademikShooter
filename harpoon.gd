extends "res://siege_gear.gd"

func _ready() -> void:
	super()
	var barb: Node3D = _tools[Props.HARPOON].get_node("Barb")
	barb.reparent(_tools[Props.STAKE].get_node("Spike"),false)
	barb.scale = Vector3(0.69,0.63,0.8)
	barb.position = Vector3(0,33,-360)
	names[Props.STAKE] = "Harpun"

func _carry(phase: float, time: float) -> void:
	if time <= _last_time:
		return
	super(phase,time)
	var tilt := sin(loading*PI)
	_rig.position += Vector3(79+70*tilt,-53-50*tilt,0)*_rig.scale.x
