extends "res://horde_replay.gd"

const Gear = preload("res://harpoon.gd")
const Hadal = preload("res://hadal.gd")

func _run() -> void:
	var camera := Camera3D.new()
	var gear := Gear.new()
	var trails := preload("res://night_trails.gd").new()
	camera.add_child(gear)
	root.add_child(camera)
	root.add_child(trails)
	var eye := Hadal.new()
	root.add_child(eye)
	camera.position = Hadal.START
	camera.look_at(eye.aim+Vector3.UP*15)
	_expect(not gear.fire_at(Gear.SCATTER,eye,camera,trails,0,1),"Salwa ponad okiem nie trafia")
	camera.look_at(eye.aim+Vector3.RIGHT*12)
	_expect(not gear.fire_at(Gear.HARPOON,eye,camera,trails,0,3),"Sam środkowy promień omija źrenicę")
	_expect(gear.fire_at(Gear.SCATTER,eye,camera,trails,0,4),"Boczny grot trafia mimo chybienia środkiem")
	_expect(gear._darts.visible_instance_count == 0,"Po salwie wszystkie lufy są puste")
	gear.hold(gear.kind_slot(Gear.SCATTER),0,1,5.2)
	_expect(gear._darts.visible_instance_count == 7,"Po przeładowaniu widać siedem grotów")
	camera.look_at(eye.aim)
	_expect(not gear.fire_at(Gear.LANCE,eye,camera,trails,0,6) and eye.health == eye.maximum-1,"Zamknięte oko odbija lancę")
	var lance := gear.kind_slot(Gear.LANCE)
	gear.charge = 0.5
	gear.hold(lance,0,1,8.0)
	var partial := gear._jewels.visible_instance_count
	_expect(partial > 0 and not gear._dawn.is_visible_in_tree(),"W połowie ładowania świecą kamienie, ale nie gwiazda")
	gear.charge = 1.0
	gear.hold(lance,0,1,8.0+Gear.CHARGE_TIME/2)
	_expect(gear._jewels.visible_instance_count > partial and gear._dawn.is_visible_in_tree(),"Przy pełnym ładunku rozbłyska gwiazda")
	gear.charge = 0.0
	gear.hold(lance,0,1,8.5)
	_expect(gear._jewels.visible_instance_count == 0 and not gear._dawn.is_visible_in_tree(),"Anulowanie gasi koronę")
	eye.free()
	var surface := preload("res://breakwater.gd").new()
	root.add_child(surface)
	camera.position = Vector3(0,26.1,24)
	var time := 9.0
	for kind in [Gear.SCATTER,Gear.PULSE,Gear.LANCE,Gear.HARPOON]:
		var before := surface.health
		camera.look_at(surface.aim)
		var hit := gear.fire_at(kind,surface,camera,trails,0,time)
		_expect(hit and surface.health == before-1,"Jeden strzał w grupę oczu gasi tylko jedno: "+gear.kind_name(kind))
		gear.hold(gear.kind_slot(kind),0,1,time+0.12)
		trails.advance(gear.interval(kind))
		time += gear.interval(kind)
	surface.free()
	trails.free()
	camera.free()
	print("CHECK_HARPOON: failed=",failures)
	quit(int(failures != 0))
