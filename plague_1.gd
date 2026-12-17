extends Node3D

const TITLE := "Krwawy grad"
const TIP := "Zejdź w bok z toru gradu!"

var _rain := preload("res://plague_rain.gd").new([
	Vector2(-3,-8), Vector2(2,-7), Vector2(-1,-5), Vector2(1.7,-3),
	Vector2(-1.8,-1.5), Vector2.ZERO, Vector2(1.9,0.7), Vector2(-2,1.2),
	Vector2(3.4,-9), Vector2(-2.2,-6.5), Vector2(0,-3.2), Vector2(0.3,-0.4),
	Vector2(-2.5,-3.5), Vector2(2.8,-5.2), Vector2(-4,-9.5), Vector2(0,-6),
	Vector2(2.1,-2), Vector2(-1.6,-2.7)
],0.9,0.08)

func _ready() -> void:
	var shard := SphereMesh.new()
	shard.radial_segments = 5
	shard.rings = 2
	_rain.shower(self,shard,16,preload("res://plague_1_hail.gdshader"))

func advance(game, before: float, age: float) -> void:
	if _rain.strike(game,before,age,to_local(game.player.position),1.7,1.3):
		game._hurt(24)
