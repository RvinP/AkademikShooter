extends Node3D

const Watcher := preload("res://watcher.gd")
var _hunter: Watcher

func _init(index: int, clan: int, axe: bool) -> void:
	_hunter = Watcher.new(index, Watcher.AXE if axe else Watcher.SPEAR, clan)
	add_child(_hunter)

func pose(time: float, speed: float, strike: float, guard: float, fallen: float) -> void:
	_hunter.strike = strike
	_hunter.fallen = fallen
	_hunter.pose(time, speed, to_global(Vector3(0, 1.6, 6)), guard)
