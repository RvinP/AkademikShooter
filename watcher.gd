extends Node3D

const HUNTER := preload("res://watcher_hunter.glb")
const Pelt := preload("res://watcher_pelt.gd")
const THIGH := 0.435
const SHIN := 0.428
const EYES := Vector3(0, 0.11, 0.106)
enum { SCOUT, SPEAR, AXE }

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

var throw_phase := -1.0
var strike := 0.0
var fallen := 0.0
var _hunter: Node3D
var _rig: Skeleton3D
var _right: LimbSet
var _left: LimbSet
var _weapon: int
var _armed: LimbSet
var _hips: int
var _spine: int
var _head: int
var _jaw: int
var _brow: int
var _upper: int
var _lower: int
var _cloak: int
var _hair: int
var _beard: int
var _offset: float
var _phase: float
var _speed := 0.0
var _previous := -1.0
var _yaw := 0.0
var _build: float

func _init(index: int, weapon := SCOUT, clan := 0) -> void:
	_offset = index * 2.4
	_phase = _offset
	_build = sin(_offset * 0.82)
	_weapon = weapon
	_hunter = HUNTER.instantiate() as Node3D
	add_child(_hunter)
	_hunter.scale = Vector3(1.09 + 0.07 * _build, 0.981 + 0.025 * cos(_offset), 1.05)
	_rig = _hunter.get_node("Skeleton3D")
	_hips = _rig.find_bone("Hips")
	_spine = _rig.find_bone("Spine")
	_head = _rig.find_bone("Head")
	_jaw = _rig.find_bone("Jaw")
	_brow = _rig.find_bone("Brow")
	_upper = _rig.find_bone("UpperLids")
	_lower = _rig.find_bone("LowerLids")
	_cloak = _rig.find_bone("Cloak")
	_hair = _rig.find_bone("Hair")
	_beard = _rig.find_bone("Beard")
	_right = LimbSet.new(_rig, "R", -1.0)
	_left = LimbSet.new(_rig, "L", 1.0)
	_armed = _left if weapon == SCOUT else _right
	_rig.set_bone_pose_scale(_head, Vector3(1.02 + 0.05 * _build, 1.04, 1.04))
	_rig.set_bone_pose_scale(_brow, Vector3(1.04, 1.18, 1.24))
	_rig.set_bone_pose_scale(_rig.find_bone("Nose"), Vector3(1.28 + 0.13 * _build, 0.89, 0.74))
	_rig.set_bone_pose_scale(_rig.find_bone("Mouth"), Vector3(1.12 - 0.09 * _build, 1.28, 1.12))
	_rig.set_bone_pose_scale(_rig.find_bone("Cheeks"), Vector3(1.06, 1.13, 1.18))
	_rig.set_bone_pose_scale(_beard, Vector3(1.06, 0.91 + 0.22 * cos(_offset), 1.06))
	_rig.set_bone_pose_scale(_hair, Vector3(1.07, 1.12 + 0.12 * _build, 1.1))
	var body: MeshInstance3D = _rig.get_node("Hunter")
	var hide := Pelt.dress(_offset, clan)
	hide.set_shader_parameter("crop", 0.39 * (index % 3))
	body.material_override = hide
	body.lod_bias = 0.72
	if weapon != SPEAR:
		_rig.set_bone_pose_scale(_rig.find_bone("Lance"), Vector3.ONE * 0.001)
		Pelt.equip_axe(_rig, _armed.hand, hide)

func eyes() -> Vector3:
	return _rig.to_global(_rig.get_bone_global_pose(_head) * EYES)

func throwing_hand() -> Vector3:
	return _rig.to_global(_rig.get_bone_global_pose(_right.hand) * Vector3(0.041, -0.105, 0.01))

func pose(time: float, speed: float, viewer: Vector3, guard := 0.0) -> void:
	var delta := clampf(time - _previous, 0.0, 0.15)
	_previous = time
	_speed = move_toward(_speed, speed, delta * 7.0)
	var standing := 1.0 - fallen
	var hit := strike
	var load := guard
	if _weapon == SCOUT:
		hit = smoothstep(0.33, 0.60, strike) * (1.0 - smoothstep(0.68, 1.0, strike))
		load = smoothstep(0.0, 0.33, strike) * (1.0 - smoothstep(0.36, 0.58, strike))
	hit *= standing
	load *= (1.0 - hit) * standing
	var run := smoothstep(0.0, 0.68, _speed) * standing * (1.0 - 0.87 * hit - 0.57 * load)
	_phase += TAU * delta * (0.95 + 1.18 * _speed + 0.06 * _build) * smoothstep(0.0, 0.27, _speed)
	var breath := sin(time * 3.34 + _offset + 0.31 * sin(time * 1.84)) * standing
	var swing := sin(_phase) * run
	var lift := -cos(2.0 * _phase) * run
	var hip := Vector3(-0.035 * cos(_phase) * run, 0.906 - 0.049 * run + 0.037 * lift, 0.0)
	hip.y += 0.007 * breath * (1.0 - run) - 0.067 * hit - 0.035 * load
	hip.z = 0.11 * hit - 0.047 * load
	_hunter.rotation.x = -1.58 * fallen
	_hunter.position.y = 0.18 * fallen
	_rig.set_bone_pose_position(_hips, hip)
	var cast := smoothstep(0.0, 0.34, throw_phase) * (1.0 - smoothstep(0.74, 1.0, throw_phase)) * standing
	var drive := smoothstep(0.32, 0.64, throw_phase)
	var lean := (0.143 + 0.24 * run + 0.021 * _build + 0.018 * breath - 0.043 * lift) * standing
	var twist := 0.21 * swing + _armed.sign_x * (0.13 * standing + 0.41 * load - 0.7 * hit)
	lean += 0.34 * hit - 0.08 * load + cast * lerpf(-0.24, 0.14, drive)
	twist = lerpf(twist, lerpf(-0.58, 0.54, drive), cast)
	var torso := Quaternion.from_euler(Vector3(lean, twist, -0.069 * swing + 0.014 * breath))
	_rig.set_bone_pose_rotation(_spine, torso)
	_rig.set_bone_pose_rotation(_cloak, Quaternion(Vector3.RIGHT, 0.12 * run + 0.06 * lift - 0.18 * fallen))
	_leg(_right, _phase, hip, run, hit)
	_leg(_left, _phase + PI, hip, run, hit)
	_arm(_right, torso, swing, run, cast, drive, hit, load)
	_arm(_left, torso, swing, run, cast, drive, hit, load)
	_gaze(_rig.to_local(viewer), hip, torso, breath, time, delta, hit)

func _leg(side: LimbSet, phase: float, hip: Vector3, run: float, hit: float) -> void:
	var s := side.sign_x
	var rear := maxf(sin(phase - 0.63), 0.0)
	var passing := maxf(-cos(phase), 0.0)
	var roll := run * (1.04 * rear - 0.17 * maxf(-sin(phase), 0.0))
	var ankle_y := 0.077 + run * (0.145 * rear + 0.126 * rear * rear + 0.11 * passing)
	var reach := 0.24 + 0.19 * _speed
	var planted := -_armed.sign_x * s * (0.11 + 0.15 * hit)
	var z := lerpf(planted, -reach * sin(phase), run) - hip.z
	var x := s * lerpf(0.091, 0.009, run) - hip.x
	var drop := hip.y - ankle_y
	var distance_sq := x * x + drop * drop + z * z
	var bend := acos(clampf((distance_sq - THIGH * THIGH - SHIN * SHIN) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	var angle := atan2(-z, Vector2(x, drop).length()) - atan2(SHIN * sin(bend), THIGH + SHIN * cos(bend))
	var thigh := Quaternion(Vector3.BACK, atan2(x, drop)) * Quaternion(Vector3.RIGHT, angle)
	var knee := Quaternion(Vector3.RIGHT, bend)
	var foot := Quaternion.from_euler(Vector3(roll, s * (0.21 - 0.16 * run + 0.27 * fallen), 0.0))
	_rig.set_bone_pose_rotation(side.thigh, thigh)
	_rig.set_bone_pose_rotation(side.knee, knee)
	_rig.set_bone_pose_rotation(side.foot, (thigh * knee).inverse() * foot)

func _arm(side: LimbSet, torso: Quaternion, swing: float, run: float, cast: float, drive: float, hit: float, load: float) -> void:
	var s := side.sign_x
	var pump := swing * s
	var pitch := 0.17 + 0.22 * run + 0.84 * pump
	var reach := pitch - 0.74 - 0.65 * run
	var spread := s * (0.32 + 0.12 * run)
	var rake := spread * 0.33
	var shaft := 0.0
	if side == _armed:
		var spear := _weapon == SPEAR
		pitch = lerpf(0.17 + 0.61 * pump + (0.52 if spear else -1.41) * load, -1.22, hit)
		reach = lerpf(-1.04 + 0.39 * pump + (0.32 if spear else -1.48) * load, -1.93, hit)
		spread = s * (0.36 + 0.28 * load - 0.31 * hit)
		rake = s * (0.17 - 0.61 * hit)
		shaft = lerpf(-0.39 + 0.13 * pump - (0.12 if spear else 1.57) * load, -0.086, hit)
	else:
		pitch = lerpf(pitch, -0.86, load) + 0.65 * hit
		reach = lerpf(reach, -1.97, load) + 0.4 * hit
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
	var arm := Quaternion(Vector3.RIGHT, pitch * (1.0 - fallen)) * Quaternion(Vector3.BACK, spread + s * 0.55 * fallen)
	var forearm := Quaternion(Vector3.RIGHT, lerpf(reach, -0.06, fallen)) * Quaternion(Vector3.BACK, rake + s * 0.74 * fallen)
	_rig.set_bone_pose_rotation(side.arm, torso.inverse() * arm)
	_rig.set_bone_pose_rotation(side.elbow, arm.inverse() * forearm)
	var wrist := Quaternion(Vector3.RIGHT, 0.16 + pump * 0.11)
	if side == _armed:
		wrist = forearm.inverse() * Quaternion.from_euler(Vector3(lerpf(shaft, 0.0, fallen), -s * (0.16 * hit + 0.09), s * fallen))
	_rig.set_bone_pose_rotation(side.hand, wrist)

func _gaze(viewer: Vector3, hip: Vector3, torso: Quaternion, breath: float, time: float, delta: float, hit: float) -> void:
	var neck := hip + Vector3.UP * 0.13 + torso * Vector3(0.0, 0.54, 0.065)
	var target := viewer - neck - EYES
	_yaw = move_toward(_yaw, clampf(atan2(target.x, target.z), -1.19, 1.19), delta * 5.2)
	var pitch := -atan2(target.y, Vector2(target.x, target.z).length())
	var near := 1.0 - smoothstep(0.9, 2.2, target.length())
	var cant := 0.047 * sin(_offset + time * 0.81) + 0.018 * breath + near * _build * 0.18
	var head := Quaternion.from_euler(Vector3(clampf(pitch, -0.42, 0.48) + 0.067, _yaw, cant))
	head = head.slerp(Quaternion(Vector3.UP, 0.69), fallen)
	_rig.set_bone_pose_rotation(_head, torso.inverse() * head)
	_rig.set_bone_pose_rotation(_jaw, Quaternion(Vector3.RIGHT, 0.022 + 0.019 * breath + 0.048 * _speed + 0.077 * hit + near * (0.089 + 0.045 * breath)))
	_rig.set_bone_pose_rotation(_beard, Quaternion(Vector3.RIGHT, 0.05 * breath + 0.10 * hit))
	_rig.set_bone_pose_rotation(_hair, Quaternion(Vector3.RIGHT, 0.038 * breath + 0.10 * _speed))
	var beat := fposmod(time + _offset, 6.7 + 1.47 * _build)
	var blink := smoothstep(4.0, 4.064, beat) * (1.0 - smoothstep(4.076, 4.18, beat))
	var close := maxf(blink, fallen)
	var stare := near * (1.0 - close)
	_rig.set_bone_pose_position(_upper, Vector3(0, 0.109 - 0.009 * close + 0.0026 * stare, 0.093))
	_rig.set_bone_pose_position(_lower, Vector3(0, 0.11 + 0.004 * close - 0.0016 * stare, 0.093))
	_rig.set_bone_pose_position(_brow, Vector3(0, 0.122 - 0.002 * hit + 0.0007 * breath, 0.112))
	var glance := Quaternion.from_euler(Vector3(-0.063, 0.024 * breath, 0))
	_rig.set_bone_pose_rotation(_right.eye, glance)
	_rig.set_bone_pose_rotation(_left.eye, glance)
