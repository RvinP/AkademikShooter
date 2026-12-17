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
	var eye_origin: Vector3

	func _init(rig: Skeleton3D, side: String, direction: float) -> void:
		sign_x = direction
		thigh = rig.find_bone("Thigh" + side)
		knee = rig.find_bone("Knee" + side)
		foot = rig.find_bone("Foot" + side)
		arm = rig.find_bone("Arm" + side)
		elbow = rig.find_bone("Elbow" + side)
		hand = rig.find_bone("Hand" + side)
		eye = rig.find_bone("Eye" + side)
		eye_origin = rig.get_bone_rest(eye).origin

var _rig: Skeleton3D
var _right: LimbSet
var _left: LimbSet
var _offset: float
var _phase: float
var _speed := 0.0
var _previous := -1.0
var _upper_lids: int
var _lower_lids: int
var _lid_rest: Vector3
var _squint: float
var _blink_interval: float

func _init(index: int) -> void:
	_offset = index * 2.4
	_phase = _offset
	var hunter := HUNTER.instantiate() as Node3D
	add_child(hunter)
	hunter.scale = Vector3(1.0 + 0.09 * sin(_offset), 1.0 + 0.047 * cos(_offset), 1.0)
	_rig = hunter.get_node("Skeleton3D")
	_right = LimbSet.new(_rig, "R", -1.0)
	_left = LimbSet.new(_rig, "L", 1.0)
	_portrait()

func _portrait() -> void:
	var silver := cos(_offset * 1.7)
	var breadth := sin(_offset * 0.82)
	var profile := cos(_offset * 0.68)
	_tint(silver, breadth, profile)
	_rig.set_bone_pose_scale(_rig.find_bone("Beard"), Vector3(1.0 + breadth * 0.11, 0.92 + 0.49 * sin(_offset), 1.0))
	_rig.set_bone_pose_scale(_rig.find_bone("Hair"), Vector3(1.0 + profile * 0.07, 1.0 + 0.23 * cos(_offset), 1.0))
	_rig.set_bone_pose_scale(_rig.find_bone("Jaw"), Vector3(1.0 + 0.15 * breadth, 1.0 - 0.11 * profile, 1.0 + 0.08 * breadth))
	_rig.set_bone_pose_scale(_rig.find_bone("Nose"), Vector3(1.0 - profile * 0.23, 1.0 + profile * 0.087, 0.94 + 0.19 * profile))
	_rig.set_bone_pose_scale(_rig.find_bone("Mouth"), Vector3(1.0 + 0.16 * silver, 1.0 - 0.18 * breadth, 1.0))
	_rig.set_bone_pose_scale(_rig.find_bone("Cheeks"), Vector3(1.0 + 0.07 * silver, 1.0, 1.0 - 0.12 * breadth))
	_rig.set_bone_pose_rotation(_rig.find_bone("Brow"), Quaternion(Vector3.BACK, 0.086 * sin(_offset)))
	_upper_lids = _rig.find_bone("UpperLids")
	_lower_lids = _rig.find_bone("LowerLids")
	_lid_rest = _rig.get_bone_rest(_upper_lids).origin
	_squint = 0.12 + 0.11 * sin(_offset)
	_blink_interval = 4.9 + 1.47 * breadth

func _tint(silver: float, breadth: float, profile: float) -> void:
	var hide := ShaderMaterial.new()
	hide.shader = HIDE
	hide.set_shader_parameter("silver", 1.0 + 0.32 * silver)
	hide.set_shader_parameter("complexion", Vector3(0.87, 0.88, 0.88) + Vector3(0.19, 0.24, 0.28) * breadth)
	hide.set_shader_parameter("iris", 0.5 + 0.5 * profile)
	hide.set_shader_parameter("seed", _offset)
	_rig.get_node("Hunter").material_override = hide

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
	var gaze := head.inverse() * (viewer - neck)
	var glance := 0.024 * tanh(7.0 * sin(time * 2.48 + _offset))
	_eye(_right, gaze, glance)
	_eye(_left, gaze, glance)
	_blink(time)

func _blink(time: float) -> void:
	var beat := fposmod(time + _offset, _blink_interval)
	var blink := smoothstep(0.0, 0.073, beat) * (1.0 - smoothstep(0.104, 0.249, beat))
	var closure := lerpf(_squint, 1.0, blink)
	_rig.set_bone_pose_position(_upper_lids, _lid_rest + Vector3(0.0, -0.0077, 0.0009) * closure)
	_rig.set_bone_pose_position(_lower_lids, _lid_rest + Vector3(0.0, 0.0019, 0.0003) * closure)

func _eye(side: LimbSet, gaze: Vector3, glance: float) -> void:
	var direction := (gaze - side.eye_origin).normalized()
	var pitch := clampf(-direction.y, -0.19, 0.19)
	var yaw := clampf(direction.x + glance, -0.28, 0.28)
	_rig.set_bone_pose_rotation(side.eye, Quaternion.from_euler(Vector3(pitch, yaw, 0.0)))
