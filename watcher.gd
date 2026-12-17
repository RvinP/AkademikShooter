extends Node3D

const HUNTER := preload("res://watcher_hunter.glb")
const Pelt := preload("res://watcher_pelt.gd")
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
		rig.set_bone_pose_position(arm, Vector3(0.262 * direction, 0.43, 0.0))
		rig.set_bone_pose_position(elbow, Vector3.DOWN * 0.398)
		rig.set_bone_pose_position(hand, Vector3.DOWN * 0.48)
		rig.set_bone_pose_position(eye, Vector3(0.091 * direction, 0.12, 0.14))

static var _pelt: ArrayMesh
var throw_phase := -1.0
var _rig: Skeleton3D
var _right: LimbSet
var _left: LimbSet
var _hips: int
var _spine: int
var _head: int
var _jaw: int
var _offset: float
var _phase: float
var _speed := 0.0
var _previous := -1.0
var _yaw := 0.0
var _build: float

func _init(index: int) -> void:
	_offset = index * 2.4
	_phase = _offset
	_build = sin(_offset * 0.82)
	var hunter := HUNTER.instantiate() as Node3D
	add_child(hunter)
	hunter.scale = Vector3(1.24 + 0.14 * _build, 1.22 + 0.07 * cos(_offset), 1.2)
	_rig = hunter.get_node("Skeleton3D")
	_hips = _rig.find_bone("Hips")
	_spine = _rig.find_bone("Spine")
	_head = _rig.find_bone("Head")
	_jaw = _rig.find_bone("Jaw")
	_right = LimbSet.new(_rig, "R", -1.0)
	_left = LimbSet.new(_rig, "L", 1.0)
	_rig.set_bone_pose_scale(_head, Vector3(1.0 + 0.09 * _build, 1.0, 1.0 - 0.14 * _build))
	if not _pelt:
		_pelt = Pelt.new().build(_rig)
	var body: MeshInstance3D = _rig.get_node("Hunter")
	body.mesh = _pelt
	body.skin = _rig.create_skin_from_rest_transforms()
	var hide := ShaderMaterial.new()
	hide.shader = HIDE
	hide.set_shader_parameter("seed", _offset)
	hide.set_shader_parameter("silver", 1.0 + 0.31 * cos(_offset * 1.7))
	hide.set_shader_parameter("iris", 0.5 + 0.5 * _build)
	body.material_override = hide

func throwing_hand() -> Vector3:
	return _rig.to_global(_rig.get_bone_global_pose(_right.hand) * Vector3(0.041, -0.105, 0.01))

func pose(time: float, speed: float, viewer: Vector3) -> void:
	var delta := maxf(time - _previous, 0.0)
	_speed = move_toward(_speed, speed, delta * 8.0)
	_previous = time
	var run := smoothstep(0.0, 0.64, _speed)
	_phase += TAU * delta * run * (1.22 + 0.76 * _speed + 0.068 * _build)
	var breath := sin(time * 4.48 + _offset + 0.41 * sin(time * 1.84))
	var swing := sin(_phase) * run
	var lift := -cos(2.0 * _phase) * run
	var hip := Vector3(0.023 * cos(_phase) * run, 0.804 - 0.057 * run + 0.048 * lift, 0.0)
	hip.y += 0.009 * breath * (1.0 - run)
	_rig.set_bone_pose_position(_hips, hip)
	var cast := smoothstep(0.0, 0.34, throw_phase) * (1.0 - smoothstep(0.74, 1.0, throw_phase))
	var drive := smoothstep(0.32, 0.64, throw_phase)
	var lean := 0.58 + 0.248 * run + 0.045 * _build + 0.022 * breath - 0.058 * lift
	var twist := 0.24 * swing - 0.117 * (1.0 - run)
	lean += cast * lerpf(-0.37, 0.086, drive)
	twist = lerpf(twist, lerpf(-0.58, 0.54, drive), cast)
	var torso := Quaternion.from_euler(Vector3(lean, twist, -0.089 * swing + 0.024 * breath))
	_rig.set_bone_pose_rotation(_spine, torso)
	_leg(_right, _phase, hip, run)
	_leg(_left, _phase + PI, hip, run)
	_arm(_right, torso, swing, run, cast, drive)
	_arm(_left, torso, swing, run, cast, drive)
	_gaze(_rig.to_local(viewer), hip, torso, breath, time, delta)

func _leg(side: LimbSet, phase: float, hip: Vector3, run: float) -> void:
	var s := side.sign_x
	var rear := maxf(sin(phase - 0.43), 0.0)
	var passing := maxf(-cos(phase), 0.0)
	var ankle_y := 0.135 + run * (0.13 * rear + 0.17 * rear * rear + 0.142 * passing)
	var reach := 0.29 + 0.24 * _speed
	var z := lerpf(s * 0.127, -reach * sin(phase), run)
	var x := s * lerpf(0.105, 0.021, run) - hip.x
	var drop := hip.y - ankle_y
	var distance_sq := x * x + drop * drop + z * z
	var bend := acos(clampf((distance_sq - THIGH * THIGH - SHIN * SHIN) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	var angle := atan2(-z, Vector2(x, drop).length()) - atan2(SHIN * sin(bend), THIGH + SHIN * cos(bend))
	var thigh := Quaternion(Vector3.BACK, atan2(x, drop)) * Quaternion(Vector3.RIGHT, angle)
	var knee := Quaternion(Vector3.RIGHT, bend)
	var foot := Quaternion.from_euler(Vector3(1.07 * rear * run, s * (0.21 - 0.16 * run), 0.0))
	_rig.set_bone_pose_rotation(side.thigh, thigh)
	_rig.set_bone_pose_rotation(side.knee, knee)
	_rig.set_bone_pose_rotation(side.foot, (thigh * knee).inverse() * foot)

func _arm(side: LimbSet, torso: Quaternion, swing: float, run: float, cast: float, drive: float) -> void:
	var pump := swing * side.sign_x
	var pitch := 0.23 + 0.15 * run + 1.09 * pump
	var reach := pitch - 0.52 - 0.31 * run + 0.32 * pump
	var spread := side.sign_x * (0.32 + 0.12 * run)
	var rake := spread * 0.49
	if cast > 0.0:
		if side == _right:
			var snap := smoothstep(0.446, 0.67, throw_phase)
			var follow := smoothstep(0.61, 0.8, throw_phase)
			pitch = lerpf(pitch, 1.81 + 2.48 * drive + 1.59 * follow - TAU * follow, cast)
			reach = lerpf(reach, 2.68 + 2.02 * snap + 0.66 * follow - TAU * follow, cast)
			spread = lerpf(spread, -0.91 + 0.67 * drive, cast)
			rake = lerpf(rake, -0.48 + 0.94 * follow, cast)
		else:
			pitch = lerpf(pitch, lerpf(-1.04, 1.34, drive), cast)
			reach = lerpf(reach, lerpf(-1.94, 0.43, drive), cast)
	var arm := Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.BACK, spread)
	var forearm := Quaternion(Vector3.RIGHT, reach) * Quaternion(Vector3.BACK, rake)
	_rig.set_bone_pose_rotation(side.arm, torso.inverse() * arm)
	_rig.set_bone_pose_rotation(side.elbow, arm.inverse() * forearm)
	_rig.set_bone_pose_rotation(side.hand, Quaternion(Vector3.RIGHT, 0.31 + pump * 0.16))

func _gaze(viewer: Vector3, hip: Vector3, torso: Quaternion, breath: float, time: float, delta: float) -> void:
	var neck := hip + Vector3.UP * 0.13 + torso * Vector3(0.0, 0.54, 0.065)
	var target := viewer - neck - Vector3.UP * 0.12
	_yaw = move_toward(_yaw, clampf(atan2(target.x, target.z), -1.32, 1.32), delta * 5.2)
	var pitch := -atan2(target.y, Vector2(target.x, target.z).length())
	var cant := 0.091 * sin(_offset + time * 0.81) + 0.039 * breath
	var head := Quaternion.from_euler(Vector3(clampf(pitch, -0.45, 0.52) + 0.063, _yaw, cant))
	_rig.set_bone_pose_rotation(_head, torso.inverse() * head)
	_rig.set_bone_pose_rotation(_jaw, Quaternion(Vector3.RIGHT, 0.091 + 0.08 * breath + 0.054 * _speed))
	var beat := fposmod(time + _offset, 4.9 + 1.47 * _build)
	var blink := smoothstep(0.0, 0.064, beat) * (1.0 - smoothstep(0.076, 0.18, beat))
	var lids := Vector3(1.0, 1.0 - 0.96 * blink, 1.0)
	_rig.set_bone_pose_scale(_right.eye, lids)
	_rig.set_bone_pose_scale(_left.eye, lids)
