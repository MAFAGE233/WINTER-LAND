extends Control

const Layout = preload("res://scripts/gameplay/layout.gd")
const FIR := Color("327576")
const FROST := Color("e6f4f8")
const EDGE := Color("97bacf")
var arena := false

func patch(p: Vector2,r: float,colour: Color,seed_value: float) -> void:
	var shape := PackedVector2Array()
	for i in 52:
		var a := i*TAU/52.
		var dist := r*(1.+.11*sin(5*a+seed_value)+.057*cos(8*a+seed_value))
		shape.append(p+Vector2(cos(a),sin(a))*dist)
	draw_colored_polygon(shape,colour)

func pine(p: Vector2,s: float) -> void:
	draw_circle(p+Vector2(1,1)*s,1.12*s,Color("20648036"))
	for i in 2:
		var q := p+Vector2(0,-i*.69*s)
		var w := s*(1.-.24*i)
		draw_colored_polygon(PackedVector2Array([q+Vector2(-w,w*.7),q+Vector2(0,-w),q+Vector2(w,w*.7)]),FIR if i==0 else Color("519691"))
	draw_line(p-Vector2(.44,1)*s,p-Vector2(0,1.49)*s,FROST,.32*s,true)

func _draw() -> void:
	draw_rect(Rect2(-4800,-4800,9600,9600),Color("7dacc8"))
	for i in range(-20,21):
		for j in range(-10,11):
			var wave := Vector2(i*43.+sin(j*26)*12,j*32.)
			if absf(wave.x)<248 and absf(wave.y)<248: continue
			draw_arc(wave,6,.83,2.31,9,Color("acd4e5"),1.1,true)
			draw_arc(wave+Vector2(8,0),6,.83,2.31,9,Color("cbecf4"),1.1,true)
	for i in 3:
		var frame := StyleBoxFlat.new()
		frame.bg_color = [Color("92b9cf"),Color("cbe4ec"),FROST][i]
		frame.set_corner_radius_all(19-i*4)
		draw_style_box(frame,Rect2(-250,-250,500,500).grow(10.-5*i))
	if arena:
		draw_rect(Rect2(-16,-16,32,32),Color("c6dfef"))
		for i in [-1,1]:
			draw_rect(Rect2(-16,12*i-3,32,6),Color("f6c8c8") if i<0 else Color("92cdec"))
		for r in Layout.walls(true):
			draw_rect(r,Color("416286"))
			draw_rect(Rect2(r.position-Vector2(.12,.18),r.size),Color.WHITE)
		return
	for i in 32:
		var p := Vector2(sin(i*81.3),cos(i*6.79))*176.
		patch(p,37,Color("adcece"),i)
		patch(p,33,Color("bfdddc"),i)
	for c: Vector2 in Layout.CENTRES:
		patch(c,33,Color("cee3f0"),c.x)
		patch(c,29,Color("f6fbff"),c.x)
	for d in [Vector2.RIGHT,Vector2.DOWN]:
		draw_line(-d*248,d*248,Color("e0edf3"),13,true)
		draw_line(-d*248,d*248,Color("506580"),7,true)
		draw_dashed_line(-d*248,d*248,Color("fff1ae"),.95,5,true,true)
	var lake := Layout.LAKE
	for i in 3:
		draw_circle(lake,30-i*2,[Color("afdae2"),Color.WHITE,Color("63bbda")][i])
	for i in 4:
		draw_arc(lake,12+i*3,3.3,4.6,20,Color("b8f1ff"),1.,true)
	for tree in Layout.forest():
		pine(tree,2.4+sin(tree.x)*.6)
	for house: Vector2 in Layout.HOUSES+Layout.cabins():
		draw_rect(Rect2(house-Vector2(2,2),Vector2(7,7)),Color("83aabb"))
		draw_rect(Rect2(house-Vector2(3,3),Vector2(6,6)),Color("e67d51"))
		draw_rect(Rect2(house-Vector2(3,3),Vector2(3,6)),Color("ffb767"))
		draw_line(house-Vector2(0,3),house+Vector2(0,3),FROST,.6,true)
	for v: Vector2 in Layout.CENTRES: pine(v,4.)
	pine(Vector2.ZERO,3.6)
	for v: Vector2 in Layout.STANDS: draw_circle(v,1.7,Color("2665b3"))
