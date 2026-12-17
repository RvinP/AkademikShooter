extends RefCounted

const Shell = preload("res://boss_shell.gd")
const HIDE := 0x292436
const IRON := 0x4c3b39
const GOLD := 0xe59a38
const IVORY := 0xc3b192
const FIRE := 0xffdf88
const VEIL := 0x593e47

static func _finish(parts: Shell) -> ArrayMesh:
	parts.generate_normals()
	return parts.commit()

static func mount(grip: Vector3) -> ArrayMesh:
	var parts := Shell.new()
	parts.profile(Vector3(0, 2.06, -1.84), Vector3.BACK, PackedVector2Array([
		Vector2(0, 0), Vector2(0.16, 0.53), Vector2(0.64, 0.78), Vector2(1.44, 0.64),
		Vector2(2.32, 0.8), Vector2(2.99, 0.76), Vector2(3.43, 0.48), Vector2(3.58, 0)
	]), HIDE, 0.0, 20)
	parts.curve(Vector3(0, 2.0, 0.96), Vector3(0, 2.85, 1.17), Vector3(-0.1, 3.16, 1.85), 0.69, HIDE, 0.31)
	parts.profile(Vector3(-0.1, 3.39, 1.67), Vector3(0, -0.97, 0.94), PackedVector2Array([
		Vector2(0, 0), Vector2(0.14, 0.31), Vector2(0.33, 0.4), Vector2(0.68, 0.235),
		Vector2(0.87, 0.29), Vector2(0.97, 0.26), Vector2(1.0, 0)
	]), IVORY, 0.1, 16)
	parts.curve(Vector3(-0.1, 3.38, 1.92), Vector3(-0.1, 3.17, 2.34), Vector3(-0.1, 2.72, 2.67), 0.112, GOLD, 0.03, 1.0)
	for i in 10:
		var f := i / 9.0
		var root := Vector3(0, 3.28 - 0.49 * f, 1.68 - f)
		parts.curve(root, root + Vector3(0.1, 0.41, -0.41), root + Vector3(-0.21, 0.32, -1.23), 0.15, VEIL, 0.0, 0.5)
		var tip := Vector3(0.54 * cos(i * 2.4), 1.26 + 0.54 * sin(i * 2.4), -4.5 - f)
		parts.curve(Vector3(0, 2.32, -1.46), Vector3(tip.x, 2.46, -2.6), tip, 0.19, VEIL, 0.0, 0.5)
	for side: int in [-1, 1]:
		_barding(parts, side)
	_knight(parts, grip)
	return _finish(parts)

static func _barding(parts: Shell, s: int) -> void:
	var ear := Vector3(s * 0.18 - 0.1, 3.26, 1.8)
	parts.curve(ear, ear + Vector3(s * 0.1, 0.26, -0.08), ear + Vector3(s * 0.16, 0.49, 0.02), 0.112, HIDE)
	var eye := Vector3(s * 0.27 - 0.1, 3.15, 2.15)
	parts.curve(eye, eye + Vector3(s * 0.13, 0.06, 0), eye + Vector3(s * 0.4, 0.04, -0.43), 0.086, FIRE, 0.0, 0.75)
	parts.curve(eye + Vector3(0, 0.11, 0), ear, ear + Vector3(s * 0.47, 0.19, -0.55), 0.092, GOLD, 0.0, 1.0)
	var bit := Vector3(s * 0.26 - 0.1, 2.57, 2.49)
	parts.curve(bit, eye + Vector3(s * 0.08, -0.13, -0.1), ear, 0.043, GOLD, 0.04, 1.0)
	parts.curve(bit, Vector3(s * 0.69, 2.45, 1.33), Vector3(-0.44, 3.27, 0.85), 0.032, GOLD, 0.025, 1.0)
	parts.curve(bit + Vector3(0, 0.03, 0.12), bit + Vector3(-s * 0.065, 0.02, 0.19), bit + Vector3(-s * 0.09, -0.12, 0.21), 0.069, HIDE, 0.04)
	for i in 4:
		var edge := Vector3(s * (0.67 + 0.046 * i), 2.46 - 0.17 * i, 1.37 - i * 0.26)
		parts.curve(Vector3(0, 1.71 - 0.074 * i, 1.72 - 0.06 * i), edge + Vector3(0, -0.31, 0.24), edge, 0.097, GOLD if i == 0 else IVORY, 0.025, 1.0)

static func _knight(parts: Shell, grip: Vector3) -> void:
	parts.profile(Vector3(0, 2.49, -0.16), Vector3(0, 1.0, 0.27), PackedVector2Array([
		Vector2(0, 0.52), Vector2(0.48, 0.37), Vector2(0.91, 0.44), Vector2(1.36, 0.63),
		Vector2(1.56, 0.58), Vector2(1.7, 0.31), Vector2(1.84, 0.22)
	]), IRON, 1.0, 16)
	parts.profile(Vector3(0, 4.05, 0.37), Vector3.UP, PackedVector2Array([
		Vector2(0, 0.12), Vector2(0.18, 0.33), Vector2(0.43, 0.36), Vector2(0.48, 0.42),
		Vector2(0.53, 0.36), Vector2(0.76, 0.29), Vector2(0.99, 0)
	]), IRON, 1.0, 12)
	parts.curve(Vector3(-0.31, 4.5, 0.58), Vector3(0, 4.43, 0.77), Vector3(0.31, 4.5, 0.58), 0.046, FIRE, 0.046, 0.75)
	parts.curve(Vector3(0, 4.95, 0.51), Vector3(0, 4.57, 0.78), Vector3(0, 4.24, 0.76), 0.079, GOLD, 0.021, 1.0)
	for s: int in [-1, 1]:
		for i in 3:
			var crown := Vector3(s * 0.32, 4.59, 0.55 - i * 0.17)
			parts.curve(crown, crown + Vector3(s * 0.29, 0.25, -0.09), crown + Vector3(s * (0.25 + 0.11 * i), 0.89 - 0.2 * i, -0.51), 0.103, GOLD, 0.0, 1.0)
		var shoulder := Vector3(s * 0.56, 3.93, 0.22)
		var elbow := Vector3(s * 0.85, 3.34, -0.12)
		var hand := grip if s > 0 else Vector3(-0.44, 3.27, 0.85)
		parts.curve(shoulder, shoulder + Vector3(s * 0.19, -0.2, 0), elbow, 0.29, IRON, 0.15, 1.0)
		parts.curve(elbow, elbow.lerp(hand, 0.48), hand, 0.179, GOLD, 0.13, 1.0)
		parts.curve(shoulder, shoulder + Vector3(s * 0.27, 0.08, 0), shoulder + Vector3(s * 0.51, 0.27, -0.25), 0.31, GOLD, 0.0, 1.0)
		var knee := Vector3(s * 0.79, 2.35, 0.57)
		parts.curve(Vector3(s * 0.23, 2.74, -0.13), Vector3(s * 0.7, 2.7, 0.2), knee, 0.27, IRON, 0.21, 1.0)
		parts.curve(knee, Vector3(s * 0.87, 1.91, 0.23), Vector3(s * 0.87, 1.53, 0.35), 0.21, IRON, 0.15, 1.0)
		for i in 7:
			var tip := Vector3(s * (0.5 + 0.15 * i), 1.76 + 0.37 * i, -4.16 - 0.56 * sin(i * 7.3))
			parts.curve(shoulder, Vector3(s, 3.68 + 0.13 * i, -1.41), tip, 0.23, VEIL, 0.0, 0.5)

static func lance(reach: float) -> ArrayMesh:
	var parts := Shell.new()
	parts.profile(Vector3.ZERO, Vector3.BACK, PackedVector2Array([
		Vector2(-1.68, 0), Vector2(-1.51, 0.14), Vector2(-1.39, 0.084), Vector2(0.17, 0.067),
		Vector2(0.27, 0.27), Vector2(0.53, 0.1), Vector2(reach - 0.91, 0.056), Vector2(reach - 0.78, 0.11)
	]), GOLD, 1.0, 12)
	parts.profile(Vector3.BACK * reach, Vector3.FORWARD, PackedVector2Array([
		Vector2(0, 0), Vector2(0.68, 0.19), Vector2(0.85, 0.052)
	]), FIRE, 0.75, 6)
	for s: int in [-1, 1]:
		parts.curve(Vector3(0, 0, reach - 0.65), Vector3(s * 0.17, 0, reach - 0.8), Vector3(s * 0.25, 0, reach - 1.12), 0.08, GOLD, 0.0, 1.0)
	return _finish(parts)

static func thigh() -> ArrayMesh:
	var parts := Shell.new()
	parts.profile(Vector3.ZERO, Vector3.BACK, PackedVector2Array([
		Vector2(-0.48, 0), Vector2(-0.31, 0.31), Vector2(0.1, 0.44), Vector2(0.54, 0.36),
		Vector2(0.79, 0.19), Vector2(1.06, 0.17), Vector2(1.17, 0)
	]), HIDE, 0.0, 12)
	return _finish(parts)

static func shank() -> ArrayMesh:
	var parts := Shell.new()
	parts.profile(Vector3.ZERO, Vector3.BACK, PackedVector2Array([
		Vector2(-0.11, 0), Vector2(0, 0.19), Vector2(0.21, 0.14), Vector2(0.58, 0.095),
		Vector2(0.66, 0.14), Vector2(0.82, 0.105)
	]), IVORY, 0.0, 12)
	parts.profile(Vector3.ZERO, Vector3.BACK, PackedVector2Array([
		Vector2(0.72, 0.11), Vector2(0.78, 0.18), Vector2(1.0, 0.22), Vector2(1.0, 0)
	]), GOLD, 1.0, 10)
	return _finish(parts)
