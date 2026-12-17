extends Node3D

const Hunter = preload("res://watcher.gd")
const LINE := "Cholera, to nie wygląda tak, jak sobie wyobrażaliśmy."
const STEP := 5.0
const SPEAK := 7.0
const END := 12.0
const EXIT := Vector3(0,0,1.4)
var pair: Array[Hunter] = []
var speaking := false

func _ready() -> void:
	for index in [1,4]:
		var hunter := Hunter.new(index)
		add_child(hunter)
		pair.append(hunter)
	var side := OmniLight3D.new()
	side.position = Vector3(-2.39,1.96,-4.75)
	side.light_color = Color("ffe2bc")
	side.omni_range = 2.8
	side.light_energy = 4.6
	add_child(side)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-0.4,2.36,-6.18)
	rim.light_color = Color("c7defd")
	rim.omni_range = 3.2
	rim.light_energy = 3.6
	add_child(rim)

func advance(last: float, game) -> void:
	var time: float = game.elapsed
	var walk := smoothstep(STEP,6.8,time)
	game.player.position = game.pod.position.lerp(EXIT,walk)
	var camera: Camera3D = game.camera
	var head: Vector3 = game.player.position + Vector3.UP*1.62
	var turn := smoothstep(5.65,7.3,time)
	pair[0].position = Vector3(-2.73+0.88*turn,0,-6.7+1.08*turn)
	pair[1].position = Vector3(-2.09+1.09*turn,0,-7.42+1.11*turn)
	var pace := 1.7*turn*(1.0-turn)
	for hunter in pair:
		hunter.rotation.y = atan2(head.x-hunter.position.x,head.z-hunter.position.z)+pace
		hunter.pose(time,pace,head)
	var eyes := pair[0].eyes()
	var gaze := eyes.lerp(pair[1].eyes(),0.41)
	camera.global_position = head+Vector3(0.047*sin(walk*PI*4),-0.058*absf(sin(walk*PI*4)),0)
	camera.look_at((head+Vector3.FORWARD*7).lerp(gaze,turn))
	camera.fov = lerpf(77,47,turn)
	if time > 7.8:
		var close := smoothstep(7.8,11.5,time)
		camera.global_position = eyes + Vector3(0.64-0.48*close,0.008,1.49-0.74*close)
		camera.look_at(gaze.lerp(eyes,close)-Vector3.UP*0.044)
		camera.fov = 34.0
	for beat in [5.45,5.91,6.34,6.69]:
		if last < beat and time >= beat:
			game.sound.play("step")
	if last < SPEAK and time >= SPEAK and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices := DisplayServer.tts_get_voices_for_language("pl")
		if not voices.is_empty():
			DisplayServer.tts_speak(LINE,voices[0],85,0.87,0.96)
			speaking = true

func draw(hud, time: float) -> void:
	var black := Color.BLACK
	black.a = smoothstep(11.15,11.64,time)
	hud._panel(Rect2(0,0,1280,720),black)
	var height := 55.0*smoothstep(STEP,6.4,time)*(1.0-smoothstep(11.6,END,time))
	hud._panel(Rect2(0,0,1280,height),Color.BLACK)
	hud._panel(Rect2(0,720-height,1280,height),Color.BLACK)
	if time >= SPEAK and time < 11.55:
		hud._center(LINE,702,25)
	hud._text("Spacja    Pomiń",1104,36,16,hud.DIM)

func pause(stopped: bool) -> void:
	if speaking:
		if stopped:
			DisplayServer.tts_pause()
		else:
			DisplayServer.tts_resume()

func _exit_tree() -> void:
	if speaking:
		DisplayServer.tts_stop()
