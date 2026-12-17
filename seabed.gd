extends Node3D

const Masonry = preload("res://masonry.gd")
const Brine = preload("res://brine.gd")
const Bottom = preload("res://sunken_vault.gd")
const BEARING := Vector3(0, -83, -34)
const BUOY := 0x7eeeea
const IRON := 0x384950
const RUST := 0x90462c

var wreck: Vector3
var taken := false
var goal: Vector3
var revealing := false
var _leg: int
var _water: Brine
var _locker := Node3D.new()
var _lamp := OmniLight3D.new()
var _gate := Node3D.new()
var _bottom: Bottom
var _age := 0.0
var _reveal := 0.0

func _init(leg: int) -> void:
	_leg = leg
	goal = Vector3(0, -39 - 4 * leg, -5)
	wreck = Vector3(15 if leg % 2 else -15, -12 - 2 * leg, 10)

func _ready() -> void:
	_water = Brine.new(_leg)
	_water.descending = true
	add_child(_water)
	var frame := Masonry.new()
	var side := signf(wreck.x)
	var list := 0.39 * sin(2.5 * _leg)
	var pitch := -0.17 - 0.12 * (_leg % 4)
	var turn := 0.36 if side > 0 else PI - 0.36
	var pose := Basis.from_euler(Vector3(list, turn, pitch))
	_ship(frame, wreck + pose * Vector3(5, -2, 0), pose, true)
	for i in 3:
		var flank := -side if i % 2 == 0 else side
		var angle := 0.67 if flank > 0 else PI - 0.67
		var tilt := -0.67 + 0.54 * cos(_leg + i * 4.5)
		var sinking := Basis.from_euler(Vector3(i * 0.71 - list, angle, tilt))
		var at := Vector3(flank * (22 + 7 * i), goal.y - 5 - 33 * i, -3 - 10 * i)
		_ship(frame, at, sinking, false)
	_supply(frame)
	_sounder(frame)
	frame.finish()
	frame.free()
	if _leg == 6:
		_bottom = Bottom.new()
		_bottom.position = BEARING
		_bottom.basis = Basis.looking_at(BEARING - goal)
		add_child(_bottom)

func advance(delta: float, eye: Vector3) -> bool:
	_water.advance(delta)
	_age += delta
	if not taken:
		_lamp.light_energy = 4.2 + 1.65 * sin(_age * 3.8)
	if not revealing:
		_gate.rotate_object_local(Vector3.UP, delta * 0.11)
		if eye.distance_squared_to(goal) > 25.0:
			return false
		if _leg < 6:
			return true
		revealing = true
		_gate.hide()
		goal = BEARING
	_reveal += delta
	_bottom.unseal(_reveal)
	return _reveal >= 7.6

func salvage() -> void:
	taken = true
	_locker.hide()

func _supply(frame: Masonry) -> void:
	_locker.position = wreck
	add_child(_locker)
	frame.at(_locker)
	frame.put(Vector3.ZERO, Vector3(2.2, 1.25, 1.22), IRON, Masonry.COPPER)
	for side: int in [-1, 1]:
		frame.put(Vector3(0, side * 0.55, 0), Vector3(2.32, 0.15, 1.38), Masonry.LAMP, Masonry.GLOW)
		frame.put(Vector3(side * 0.78, 0, 0), Vector3(0.13, 1.37, 1.46), RUST, Masonry.COPPER)
		frame.put(Vector3(side * 0.42, 0.83, 0), Vector3(0.48, 1.84, 0.48), Masonry.CREAM, Masonry.COPPER, Masonry.DRUM, Basis(Vector3.RIGHT, PI / 2))
	frame.put(Vector3(0, 1.3, 0), Vector3(0.74, 0.88, 0.74), Masonry.LAMP, Masonry.GLOW, Masonry.BALL)
	_lamp.position = Vector3.UP * 1.8
	_lamp.omni_range = 11
	_lamp.light_color = Color("ffa733")
	_locker.add_child(_lamp)

func _sounder(frame: Masonry) -> void:
	_gate.position = goal
	_gate.rotation.x = 0.44
	add_child(_gate)
	frame.at(_gate)
	for i in 48:
		var turn := Basis(Vector3.UP, TAU * i / 48)
		var rim := turn * Vector3(0, 0, 6.4)
		frame.put(rim, Vector3(0.89, 0.48, 0.84), IRON, Masonry.COPPER, Masonry.BOX, turn)
		if i % 8 < 6:
			frame.put(rim * 0.95 + Vector3.UP * 0.25, Vector3(0.83, 0.19, 0.22), BUOY, Masonry.GLOW, Masonry.BOX, turn)
		else:
			var base := rim * 1.12
			frame.beam(base, base * 1.23 + Vector3.UP * 3.8, 0.38, RUST)
			frame.beam(base * 1.23 + Vector3.UP * 3.8, base * 1.27 + Vector3.UP * 4.5, 0.31, BUOY, Masonry.GLOW)
			frame.beam(rim, rim * 1.51 + Vector3.DOWN * 17, 0.13, IRON)
			frame.put(rim * 1.51 + Vector3.DOWN * 17, Vector3.ONE * 0.56, BUOY, Masonry.GLOW, Masonry.BALL)

func _ship(frame: Masonry, bow: Vector3, pose: Basis, close: bool) -> void:
	var hull := Node3D.new()
	hull.transform = Transform3D(pose, bow)
	add_child(hull)
	frame.at(hull)
	var keel := Vector3(2, -5, 0)
	frame.beam(Vector3.ZERO, keel, 0.6, RUST)
	frame.beam(keel, Vector3(35, -6, 0), 0.94, IRON)
	for i in 17:
		var x := i * 2.0 + 1
		var beam := minf(x * 0.47, 5.4) * (1.0 - 0.12 * sin(x * 0.23))
		var deck := 0.04 * x * (1.0 - x * 0.05)
		if i < 12:
			frame.put(Vector3(x, deck, 0), Vector3(2.09, 0.35, beam * 2), 0x62544b, Masonry.COPPER)
		for side: int in [-1, 1]:
			var rail := Vector3(x, deck, beam * side)
			var joint := Vector3(x, deck - 3.8, beam * side * 0.81)
			frame.beam(joint, Vector3(x, -5 - x * 0.03, 0), 0.27, RUST)
			if i > 11:
				rail += Vector3(0, 1.9 * sin(i * 4.3), side * (i - 11) * 0.65)
			frame.beam(joint, rail, 0.32, IRON)
			if i < 11 or (i + side * _leg) % 4 == 0:
				var lean := Basis(Vector3.RIGHT, side * 0.22)
				frame.put(rail.lerp(joint, 0.5), Vector3(2.09, 4.14, 0.43), 0x46616a, Masonry.COPPER, Masonry.BOX, lean)
				frame.put(rail, Vector3(2.19, 0.36, 0.64), RUST, Masonry.COPPER)
			if close and i < 11:
				frame.beam(rail, rail + Vector3.UP, 0.07, RUST)
				frame.put(rail + Vector3.UP, Vector3(2.1, 0.07, 0.07), IRON)
				frame.put(rail + Vector3(0, -1.2, side * 0.11), Vector3(0.64, 0.64, 0.16), 0x07121b, Masonry.GLASS, Masonry.BALL)
	frame.put(Vector3(15, 2, 0), Vector3(7, 4.4, 7.1), 0x998474, Masonry.COPPER)
	frame.put(Vector3(15, 4.36, 0), Vector3(8.7, 0.42, 8.5), IRON)
	for j in 6:
		frame.put(Vector3(11.45, 3.4, j * 1.15 - 2.9), Vector3(0.23, 1.03, 0.94), 0x142536, Masonry.GLASS)
	frame.put(Vector3(21, 3, 0), Vector3(3.1, 7.5, 3.1), RUST, Masonry.COPPER, Masonry.DRUM)
	frame.put(Vector3(21, 6.23, 0), Vector3(3.3, 1.15, 3.3), IRON, Masonry.COPPER, Masonry.DRUM)
	var mast := Vector3(7, 12, 0)
	frame.beam(Vector3(8, 0, 0), mast, 0.34, IRON)
	frame.beam(Vector3(7.4, 8, -4), Vector3(7.4, 8, 4), 0.23, IRON)
	for side: int in [-1, 1]:
		frame.beam(mast, Vector3(13, 4.3, side * 4), 0.07, 0x233440)
		frame.beam(mast, Vector3(3, 0, side * 1.2), 0.07, 0x233440)
	if close:
		var hook := Vector3(-5, 4, 0)
		frame.beam(Vector3(3, 0, 0), hook, 0.25, RUST)
		frame.beam(mast, hook, 0.11, IRON)
		frame.beam(hook, hook + Vector3.DOWN * 1.2, 0.09, IRON)
