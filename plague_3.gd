extends Node3D

const TITLE := "Gorzki deszcz"
const TIP := "W bok! Omijaj kałuże trucizny!"
const DRY := 2.6

var _rain := preload("res://plague_rain.gd").new([
	Vector2(-2.55,-6.2), Vector2(2.65,-7.75), Vector2.ZERO,
	Vector2(0.85,-3.12), Vector2(-2.7,-10.9)
],0.94,0.22)

func _ready() -> void:
	_rain.shower(self,BoxMesh.new(),180,preload("res://plague_3_rain.gdshader"))
	var pool := PlaneMesh.new()
	pool.size = Vector2(5.6,5.6)
	var poison := _rain.shower(self,pool,1,preload("res://plague_3_poison.gdshader"))
	poison.set_shader_parameter("dry",DRY)

func advance(game, before: float, age: float) -> void:
	var feet := to_local(game.player.position)
	if _rain.strike(game,before,age,feet,3.1,2.45,DRY) and feet.y <= 0.15:
		game._hurt(24)
