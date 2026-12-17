extends Node3D

const Arsenal = preload("res://plaza_arsenal.gd")
const CRYPT := Vector3(0,-85,-328)

var crypt := Node3D.new()
var house := Node3D.new()

func prepare(city) -> void:
	_set_cache(crypt,CRYPT,Arsenal.STAR)
	_set_cache(house,city.house+Vector3.UP*1.6,Arsenal.ORGAN)
	house.hide()

func _set_cache(cache: Node3D, point: Vector3, weapon: int) -> void:
	cache.position = point
	add_child(cache)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Arsenal.TINT[weapon]
	var lamp := OmniLight3D.new()
	lamp.light_color = glow.albedo_color
	lamp.light_energy = 24
	lamp.omni_range = 17
	cache.add_child(lamp)
	var band := TorusMesh.new()
	band.outer_radius = 1.15
	band.inner_radius = 1.06
	band.material = glow
	for i in 3:
		var halo := MeshInstance3D.new()
		halo.mesh = band
		halo.rotation = Vector3(1.05,TAU*i/3,0)
		cache.add_child(halo)
	var crystal := MeshInstance3D.new()
	var shard := PrismMesh.new()
	shard.size = Vector3(0.54,1.5,0.54)
	shard.material = glow
	crystal.mesh = shard
	cache.add_child(crystal)

func advance(game) -> void:
	if crypt and game.ground.height_at(CRYPT) <= -80:
		_collect(game,crypt,Arsenal.STAR)
	if house and game.basilica.skyline.house_open:
		house.show()
		house.position.y = game.ground.height_at(house.position)+1.6
		_collect(game,house,Arsenal.ORGAN)

func _collect(game, cache: Node3D, weapon: int) -> void:
	cache.rotation.y = game.elapsed*1.9
	var offset: Vector3 = game.player.position-cache.position
	if Vector2(offset.x,offset.z).length() > 8 or absf(offset.y) > 16:
		return
	game.arsenal.give(game,weapon)
	game.sound.play("key")
	game.nova.pulse(cache.position,14,Arsenal.TINT[weapon])
	cache.queue_free()
	if weapon == Arsenal.STAR:
		crypt = null
	else:
		house = null
