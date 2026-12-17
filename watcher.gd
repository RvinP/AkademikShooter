extends Node3D

const HUNTER := preload("res://watcher_hunter.glb")
const HIDE := preload("res://watcher_hide.gdshader")
const THIGH := 0.435
const SHIN := 0.428

class LimbSet:
	var sign_x: float
	var thigh: int
	var knee: int
	var foot: int
	var arm: int
	var elbow: int
	var hand: int
	var eye: int

	func _init(rig: Skeleton3D, side: String, direction: float) -> void:
		sign_x = direction
		thigh = rig.find_bone("Thigh" + side)
		knee = rig.find_bone("Knee" + side)
		foot = rig.find_bone("Foot" + side)
		arm = rig.find_bone("Arm" + side)
		elbow = rig.find_bone("Elbow" + side)
		hand = rig.find_bone("Hand" + side)
		eye = rig.find_bone("Eye" + side)

var _rig: Skeleton3D
var _right: LimbSet
var _left: LimbSet
var _offset: float
var _phase: float
var _speed := 0.0
var _previous := -1.0

func _init(index: int) -> void:
	_offset = index * 2.4
	_phase = _offset
	var hunter := HUNTER.instantiate() as Node3D
	add_child(hunter)
	hunter.scale = Vector3(1.0 + 0.09 * sin(_offset), 1.0 + 0.047 * cos(_offset), 1.0)
	_rig = hunter.get_node("Skeleton3D")
	_right = LimbSet.new(_rig, "R", -1.0)
	_left = LimbSet.new(_rig, "L", 1.0)
	var hide := ShaderMaterial.new()
	hide.shader = HIDE
	hide.set_shader_parameter("silver", 1.0 + 0.32 * cos(_offset * 1.7))
	_rig.get_node("Hunter").material_override = hide
	_rig.set_bone_pose_scale(_rig.find_bone("Beard"), Vector3(1.0, 0.89 + 0.38 * sin(_offset), 1.0))
	_rig.set_bone_pose_scale(_rig.find_bone("Hair"), Vector3(1.0, 1.0 + 0.23 * cos(_offset), 1.0))

func pose(time: float, speed: float, viewer: Vector3) -> void:
	var delta := maxf(time - _previous, 0.0)
	_speed = move_toward(_speed, speed, delta * 32.0)
	_previous = time
	var run := smoothstep(0.0, 3.5, _speed)
	var rate := TAU * (1.07 + 0.14 * _speed)
	_phase += rate * delta * run
	var breath := sin(time * 3.48 + _offset + 0.41 * sin(time * 1.84))
	var swing := sin(_phase) * run
	var lift := -cos(2.0 * _phase) * run
	var hip := Vector3(0.016 * cos(_phase) * run, 0.905 - 0.098 * run + 0.049 * lift, 0.0)
	hip.y += 0.008 * breath * (1.0 - run)
	_rig.set_bone_pose_position(_rig.find_bone("Hips"), hip)
	var lean := 0.156 + 0.265 * run + 0.022 * breath - 0.036 * lift
	var twist := 0.17 * swing - 0.117 * (1.0 - run)
	var torso := Quaternion.from_euler(Vector3(lean, twist, -0.07 * swing + 0.024 * breath))
	_rig.set_bone_pose_rotation(_rig.find_bone("Spine"), torso)
	_leg(_right, _phase, hip, run, rate)
	_leg(_left, _phase + PI, hip, run, rate)
	_arm(_right, torso, swing, run, breath)
	_arm(_left, torso, swing, run, breath)
	_gaze(_rig.to_local(viewer), hip, torso, breath, time)
	_rig.set_bone_pose_rotation(_rig.find_bone("Cloak"), Quaternion(Vector3.RIGHT, run * (0.18 + 0.09 * sin(_phase * 2.0))))
	_rig.set_bone_pose_rotation(_rig.find_bone("Beard"), Quaternion(Vector3.RIGHT, 0.065 * swing - 0.026 * breath))

func _leg(side: LimbSet, phase: float, hip: Vector3, run: float, rate: float) -> void:
	var s := side.sign_x
	var reach := _speed / rate
	var rear := maxf(sin(phase - 0.43), 0.0)
	var stride := maxf(-cos(phase), 0.0)
	var ankle_y := 0.077 + run * (0.17 * rear + 0.21 * rear * rear + 0.19 * stride)
	var z := lerpf(s * 0.127, -reach * sin(phase), run)
	var x := s * lerpf(0.109, 0.013, run) - hip.x
	var drop := minf(hip.y - ankle_y, sqrt(pow(THIGH + SHIN, 2) - x * x - z * z))
	var distance := Vector3(x, drop, z).length()
	var bend := acos(clampf((distance * distance - THIGH * THIGH - SHIN * SHIN) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	var angle := atan2(-z, Vector2(x, drop).length()) - atan2(SHIN * sin(bend), THIGH + SHIN * cos(bend))
	var thigh := Quaternion(Vector3.BACK, atan2(x, drop)) * Quaternion(Vector3.RIGHT, angle)
	var knee := Quaternion(Vector3.RIGHT, bend)
	var foot := Quaternion.from_euler(Vector3(1.03 * rear * run, s * (0.21 - 0.16 * run), 0.0))
	_rig.set_bone_pose_rotation(side.thigh, thigh)
	_rig.set_bone_pose_rotation(side.knee, knee)
	_rig.set_bone_pose_rotation(side.foot, (thigh * knee).inverse() * foot)

func _arm(side: LimbSet, torso: Quaternion, swing: float, run: float, breath: float) -> void:
	var armed := side == _right
	var pump := swing * side.sign_x
	var pitch := 0.19 + 0.26 * run + pump * (0.38 if armed else 0.87)
	var spread := side.sign_x * (0.31 + run * 0.068 + 0.032 * breath)
	var arm := Quaternion(Vector3.BACK, spread) * Quaternion(Vector3.RIGHT, pitch)
	var flex := 1.13 + 0.26 * run if armed else 0.54 + 0.69 * run - 0.16 * pump
	var elbow := Quaternion(Vector3.RIGHT, -flex)
	_rig.set_bone_pose_rotation(side.arm, torso.inverse() * arm)
	_rig.set_bone_pose_rotation(side.elbow, elbow)
	if armed:
		var tilt := -1.05 + 0.68 * run + 0.11 * pump + 0.18 * sin(_offset) + 0.042 * breath
		var lance := Quaternion.from_euler(Vector3(tilt, -0.17, 0.15 * cos(_offset)))
		_rig.set_bone_pose_rotation(side.hand, (arm * elbow).inverse() * lance)
	else:
		_rig.set_bone_pose_rotation(side.hand, Quaternion(Vector3.RIGHT, 0.19 + pump * 0.23))

func _gaze(viewer: Vector3, hip: Vector3, torso: Quaternion, breath: float, time: float) -> void:
	var neck := hip + Vector3.UP * 0.13 + torso * Vector3(0.0, 0.54, 0.065)
	var target := viewer - neck - Vector3.UP * 0.11
	var yaw := atan2(target.x, target.z)
	var pitch := -atan2(target.y, Vector2(target.x, target.z).length())
	var cant := 0.069 * sin(_offset + time * 0.81) + 0.039 * breath
	var head := Quaternion.from_euler(Vector3(clampf(pitch, -0.45, 0.52) + 0.092, clampf(yaw, -1.21, 1.21), cant))
	_rig.set_bone_pose_rotation(_rig.find_bone("Head"), torso.inverse() * head)
	var gaze := head.inverse() * target.normalized()
	var eyes := Quaternion.from_euler(Vector3(clampf(-gaze.y, -0.15, 0.15), clampf(gaze.x, -0.25, 0.25), 0.0))
	_rig.set_bone_pose_rotation(_right.eye, eyes)
	_rig.set_bone_pose_rotation(_left.eye, eyes)
