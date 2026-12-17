extends Node3D

const TITLE := "Płonące głazy"
const TIP := "Uciekaj w bok przed wybuchem!"

var _rain := preload("res://plague_rain.gd").new([
	Vector2(-5.5,-9), Vector2(4.5,-9.6), Vector2.ZERO, Vector2(0,-5.2)
],0.97,0.38)

func _ready() -> void:
	var boulder := SphereMesh.new()
	boulder.radial_segments = 13
	boulder.rings = 7
	_rain.shower(self,boulder,26,preload("res://plague_2_meteor.gdshader"))

func advance(game, before: float, age: float) -> void:
	if _rain.strike(game,before,age,to_local(game.player.position),6.1,3.65):
		game._hurt(32)
