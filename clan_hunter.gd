extends Node3D

const Hide = preload("res://clan_hide.gd")
var _parts: Array[MeshInstance3D] = []
var _phase: float
var _axe: bool

func _init(index: int, clan: int, axe: bool) -> void:
	_phase = 7.77*index
	_axe = axe
	scale = Vector3.ONE*(1.04+sin(_phase)*0.08)
	var hide: Hide = Hide.get_hide(Hide.AXE if axe else Hide.SPEAR)
	var paint := hide.material.duplicate() as ShaderMaterial
	paint.set_shader_parameter("ritual",Vector3(0.52,0.73,1.1) if clan else Vector3(1.3,0.75,0.55))
	for mesh in hide.close:
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = paint
		_parts.append(part)
		add_child(part)

func _hinge(p: Vector3, tilt: Vector3) -> Transform3D:
	var turn := Basis.from_euler(tilt)
	return Transform3D(turn,p-turn*p)

func pose(time: float, speed: float, strike: float, guard: float, fallen: float) -> void:
	var breath := sin(time*3.1+_phase)
	var step := speed*sin(time*11.4+_phase)
	var root := Transform3D(Basis(Vector3.RIGHT,-1.56*fallen),Vector3.UP*(0.2*fallen+0.07*absf(step)))
	var torso := root*_hinge(Vector3.UP*0.88,Vector3(0.16+0.05*breath+0.48*strike+0.24*speed,0.28*guard-0.42*strike,0.09*step))
	_parts[3].transform = torso
	_parts[0].transform = torso*_hinge(Vector3.UP*1.52,Vector3(-0.15-0.25*strike,0.22*breath,0.12*guard))
	var slash := lerpf(-2.28,-0.27,strike) if _axe else lerpf(0.93-0.51*guard,-0.43,strike)
	_parts[2].transform = torso*_hinge(Vector3(-0.22,1.42,0),Vector3(slash+0.27*step,0.28*strike,-0.19))
	_parts[1].transform = torso*_hinge(Vector3(0.22,1.42,0),Vector3(-0.31-guard-0.46*step,-0.27,0.31))
	for i in 2:
		var side := 1-2*i
		_parts[4+i].transform = root*_hinge(Vector3.UP*0.89,Vector3(side*(0.67*step+0.36*guard-0.45*strike),0,side*0.11))
