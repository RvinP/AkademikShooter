extends Node3D

const Hunter = preload("res://watcher.gd")
const LINE := "Cholera, to nie wygląda tak, jak sobie wyobrażaliśmy."
const STEP := 5.0
const END := 12.0
const EXIT := Vector3(0,0,1.4)
var circle: Array[Hunter] = []
var dark := Environment.new()
var lamp := OmniLight3D.new()

func _ready() -> void:
	for index in [4,1,2]:
		var hunter := Hunter.new(index)
		add_child(hunter)
		circle.append(hunter)
	dark.background_mode = Environment.BG_COLOR
	dark.background_color = Color("03060a")
	dark.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	dark.ambient_light_color = Color("8597ac")
	dark.ambient_light_energy = 0.24
	dark.fog_enabled = true
	dark.fog_mode = Environment.FOG_MODE_DEPTH
	dark.fog_depth_begin = 0.64
	dark.fog_depth_curve = 1.5
	dark.fog_density = 1.0
	dark.fog_light_color = Color("060b12")
	dark.fog_sky_affect = 1.0
	lamp.light_color = Color("eff0dd")
	lamp.omni_range = 2.7
	add_child(lamp)

func advance(last: float, game) -> void:
	var time: float = game.elapsed
	var walk := smoothstep(STEP,6.8,time)
	game.player.position = game.pod.position.lerp(EXIT,walk)
	var camera: Camera3D = game.camera
	var head: Vector3 = game.player.position + Vector3.UP*1.62
	var left := smoothstep(7.10,7.84,time)
	var right := smoothstep(9.03,9.76,time)
	var creep := smoothstep(9.85,11.31,time)
	var turn := smoothstep(5.5,7.05,time)
	circle[0].position = Vector3(0.06,0,-1.7+turn)
	circle[1].position = EXIT+Vector3(-1.83+0.88*turn,0,-0.23)
	var step := smoothstep(8.02,9.66,time)
	circle[2].position = EXIT+Vector3(1.94-1.14*step,0,0.12)
	for hunter in circle:
		var gait := step if hunter == circle[2] else turn
		hunter.rotation.y = atan2(head.x-hunter.position.x,head.z-hunter.position.z)
		hunter.pose(time,1.72*gait*(1.0-gait),head)
	var eye := head + Vector3(0.047*sin(walk*PI*4),-0.058*absf(sin(walk*PI*4)),0)
	var aim := eye+Vector3.UP*(0.022+0.012*creep)
	var sight := Vector3.FORWARD.slerp((circle[0].eyes()-aim).normalized(),turn)
	sight = sight.slerp((circle[1].eyes()-aim).normalized(),left)
	sight = sight.slerp((circle[2].eyes()-aim).normalized(),right)
	var lean := 0.27*left*(1.0-right)+right*(0.092+0.12*creep)
	camera.global_position = eye+sight*lean
	camera.look_at(eye+sight*2.0)
	camera.rotate_object_local(Vector3.BACK,0.105*left-0.16*right+0.013*sin(time*4.8))
	camera.fov = 77.0-27.0*turn-19.0*left+17.0*sin(right*PI)-3.0*creep
	var trance := smoothstep(6.39,7.82,time)
	if trance > 0:
		camera.environment = dark
		dark.fog_depth_end = lerpf(56,2.45,trance)
		game.hud.tape.set_shader_parameter("trance",trance)
	lamp.position = camera.global_position+camera.basis.x*(0.34-0.66*right)+Vector3.UP*(0.035+0.15*right)
	lamp.light_energy = lerpf(3.9,0.82,left)*turn-0.26*right
	for beat in [5.45,5.91,6.34,6.69]:
		if last < beat and time >= beat:
			game.sound.play("step")
	if last < 6.93 and time >= 6.93:
		game.sound.watcher(circle[1].position,false)
	if last < 8.83 and time >= 8.83:
		game.sound.watcher(circle[2].position,false)

func draw(hud, time: float) -> void:
	var black := Color.BLACK
	black.a = smoothstep(11.15,11.64,time)
	hud._panel(Rect2(0,0,1280,720),black)
	var height := 55.0*smoothstep(STEP,6.4,time)*(1.0-smoothstep(11.6,END,time))
	hud._panel(Rect2(0,0,1280,height),Color.BLACK)
	hud._panel(Rect2(0,720-height,1280,height),Color.BLACK)
	if time >= 7.0 and time < 11.55:
		hud._center(LINE,702,25)
	hud._text("Spacja    Pomiń",1104,36,16,hud.DIM)
