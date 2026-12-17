extends "res://room_fittings.gd"

const HEIGHT := 4.8
const RISE := 0.48
const STEPS := 28

func _gallery(side: int) -> void:
	var corridor := side*36.0
	for edge: int in [-1,1]:
		var end := 43.0 + edge*30.0
		_block(Vector3(corridor,7.2,end),Vector3(6,4.8,0.18))
		_stairs(side,edge)
		var wall_x := side*(36.0+edge*3.0)
		for z in [23.5,62.5]:
			_block(Vector3(wall_x,7.2,z),Vector3(0.18,4.8,21))
		_block(Vector3(wall_x,7.2,43),Vector3(0.18,4.8,9.8))
		_surgery(side,edge)
	_deck(side,33,39,25,29)
	_deck(side,33,37,29,33)
	_deck(side,33,39,33,40)
	_deck(side,35,39,40,47)
	_deck(side,33,39,47,52)
	_deck(side,33,37,52,56)
	_deck(side,33,39,56,61)
	for opening in [Vector3(37,29,33),Vector3(35,40,47),Vector3(37,52,56)]:
		var a := Vector3(side*opening.x,HEIGHT,opening.y)
		var b := Vector3(side*opening.x,HEIGHT,opening.z)
		var out := Vector3.RIGHT * side * (2 if opening.x == 37 else -2)
		_rail(a,b)
		_rail(a,a+out)
		_rail(b,b+out)
	for z in [19,28,37,45,54,66]:
		var lamp := Vector3(corridor,8.48,z)
		_piece(self,lamp,Vector3(2.42,0.135,0.51),INK,STEEL)
		var warm: bool = z == 45 or z == 19
		_piece(self,lamp-Vector3.UP*0.08,Vector3(2.28,0.046,0.32),0xf59258 if warm else 0xbfe9fc,GLOW)
		_light(lamp-Vector3.UP*0.39,"ff9252" if warm else "b0d1ee",6.2,8.5)
	for z in [28,37,45,54]:
		_light(Vector3(corridor,3.54,z),"a1d1df",3.6,6.8)
		_piece(self,Vector3(corridor,4.46,z),Vector3(1.7,0.07,0.2),0x92bbc7,GLOW)

func _block(pos: Vector3, size: Vector3, tint := 0x888b7b, material := PLASTER) -> void:
	var wall := _solid(pos,size)
	_piece(wall,Vector3.ZERO,size,tint,material)

func _deck(side: int, left: float, right: float, start: float, end: float) -> void:
	_block(Vector3(side*(left+right)*0.5,HEIGHT-0.14,(start+end)*0.5),Vector3(right-left,0.28,end-start),0x8e8d7f,TILE)

func _bar(bars: Array[Transform3D], a: Vector3, b: Vector3, radius: float, tint: int) -> void:
	var axis := b-a
	var size := Vector3(radius*2,axis.length(),radius*2)
	var frame := Transform3D(Basis(Quaternion(Vector3.UP,axis.normalized())),(a+b)*0.5)
	_piece(self,frame.origin,size,tint,STEEL,frame.basis,ROUND)
	bars.append(frame.scaled_local(size))

func _rail(a: Vector3, b: Vector3) -> void:
	var span := (b-a).abs()
	var post := Vector3.UP*1.04
	var guard := _solid((a+b+post)*0.5,span+post+Vector3(0.058,0,0.058))
	var bars: Array[Transform3D] = []
	_bar(bars,a+post,b+post,0.048,BRASS)
	_bar(bars,a+post*0.41,b+post*0.41,0.026,INK)
	var count := ceili(span.length()*1.25)
	for i in count+1:
		var p := a.lerp(b,float(i)/count)
		_bar(bars,p,p+post,0.027,TRIM)
	guard.set_meta(&"rail_bars",bars)

func _stairs(side: int, edge: int) -> void:
	var base := Vector3(side*(36.0+edge*1.48),0,43.0+edge*28.0)
	var climb := Vector3(0,HEIGHT,-edge*10.0)
	var turn := Basis(Vector3.RIGHT,edge*atan(RISE))
	var ramp := _solid(base+climb*0.5-turn.y*0.12,Vector3(2.24,0.24,climb.length()))
	ramp.basis = turn
	_piece(ramp,Vector3.ZERO,Vector3(2.24,0.24,climb.length()),0x4b514a,STEEL)
	for i in STEPS:
		var tread := base+climb*((i+0.5)/STEPS)
		_piece(self,tread,Vector3(2.26,HEIGHT/STEPS,10.0/STEPS),0x858573,PLASTER)
		_piece(self,tread+Vector3(0,0.086,edge*0.14),Vector3(2.26,0.014,0.07),0xb29953,STEEL)
	for end: int in [-1,1]:
		var start := base+Vector3.RIGHT*end*1.09
		var bars: Array[Transform3D] = []
		for i in range(0,STEPS+1,4):
			var p := start+climb*(float(i)/STEPS)
			_bar(bars,p,p+Vector3.UP,0.031,INK)
		_bar(bars,start+Vector3.UP,start+climb+Vector3.UP,0.053,BRASS)
		var guard := _solid(start+climb*0.5+Vector3.UP*0.48,Vector3(0.06,1.08,climb.length()-0.52))
		guard.basis = turn
		guard.set_meta(&"rail_bars",bars)
	_rail(Vector3(side*(36-edge*2.95),HEIGHT,43+edge*18),Vector3(side*(36-edge*0.4),HEIGHT,43+edge*18))

func _surgery(side: int, edge: int) -> void:
	var dir := side*edge
	var center := side*(36+edge*6)
	_block(Vector3(center+dir*3,7.2,43),Vector3(0.18,4.8,18),0x647676)
	_block(Vector3(center,9.5,43),Vector3(6,0.2,18))
	for end: int in [-1,1]:
		_block(Vector3(center,7.2,43+end*9),Vector3(6,4.8,0.18))
		var lamp := Vector3(center,8.66,43+end*5)
		_piece(self,lamp,Vector3(0.37,0.12,1.94),0xcad3be,GLOW)
		_light(lamp-Vector3.UP*0.25,"c3dbc2",4.8,6.7)
	var first := get_child_count()
	if edge == side:
		_rack(center+dir*2.5,43,-dir*PI/2)
		_lockers(center,51.57,6,PI)
		_screen(center,40,2.1,PI/2)
	else:
		_lockers(center,34.45,7)
		_rack(center+dir*2.55,48,-dir*PI/2)
		_screen(center-dir,45,2.9,PI/2)
	for i in range(first,get_child_count()):
		get_child(i).position.y += HEIGHT
