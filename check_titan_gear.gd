extends SceneTree

const Gear = preload("res://titan_gear.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var camera := Camera3D.new()
	var gear := Gear.new()
	var eye := Vector3(3,120,41)
	camera.position = eye
	camera.add_child(gear)
	root.add_child(camera)
	var targets: Array[Vector3] = [eye+Vector3(0,0,-800),Vector3.INF,eye+Vector3(0,0,90),eye+Vector3(0,0,-200),eye+Vector3(50,0,-190),eye+Vector3(120,0,-190),eye+Vector3(0,0,-950)]
	var now := 0.0
	for slot in 3:
		gear.hold(slot,0,0,now)
		var hits := gear.fire(slot,eye,Vector3.FORWARD,targets,19)
		match slot:
			Gear.RAIL:
				_expect(hits == {0:12,3:12},"Iglica przebija oba cele w osi, omija bok i trupy")
			Gear.MORTAR:
				_expect(hits == {3:10,4:8},"Rój rozpryskuje się na pierwszym celu")
			Gear.ARC:
				_expect(hits == {3:3},"Burznik razi tylko najbliższy cel")
		gear.hold(slot,0,1,now)
		camera.position.x += 1
		_expect(gear._trail.is_visible_in_tree() and gear._trail.global_position == Vector3.ZERO,"Ślad zostaje w świecie po ruchu gracza")
		camera.position = eye
		now += 0.3
		gear.hold(slot,0,0,now)
		_expect(not gear._trail.visible and not gear._light.visible,"Błysk i ślad gasną")
		_expect(gear.fire(slot,eye,Vector3.UP,targets,19).is_empty(),"Chybienie nie zadaje obrażeń")
		_expect(gear.fire(slot,eye,Vector3.FORWARD,[],19).is_empty() and gear._trail.visible and gear._ribbon.get_surface_count() == 1,"Bez butów i poniżej pułapu widać strzał bez trafień")
		now += 1
	var pair: Array[Vector3] = [eye+Vector3(29,0,-200),eye+Vector3(0,0,-210)]
	_expect(gear.fire(Gear.ARC,eye,Vector3.FORWARD,pair,30) == {1:3},"Decyduje pierwsza powierzchnia, nie środek celu")
	_expect(gear.fire(Gear.RAIL,eye,Vector3.FORWARD,pair,30) == {0:12,1:12},"Większy promień finałowej pary")
	var ground: Array[Vector3] = [Vector3(23,70,31)]
	_expect(gear.fire(Gear.MORTAR,eye,Vector3.DOWN,ground,19).has(0),"Wybuch po kontakcie z ziemią")
	print("TITAN GEAR: failed=",failures)
	quit(int(failures != 0))
