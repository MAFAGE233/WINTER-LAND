extends Control

func triangle(x: float,y: float,w: float,h: float,color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x-w,y),Vector2(x,y-h),Vector2(x+w,y)]),color)

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	for i in 310:
		draw_rect(Rect2(0,i*2,430,2),Color("0c2046").lerp(Color("65d9ee"),smoothstep(0,200,i)))
	draw_circle(Vector2(327,226),38,Color("fff0b7"))
	for p: Vector2 in [Vector2(12,285),Vector2(140,224),Vector2(245,302),Vector2(404,264)]:
		triangle(p.x,480,220,480-p.y,Color("4886b7"))
		draw_colored_polygon(PackedVector2Array([p,Vector2(p.x+220,480),Vector2(p.x-28,480)]),Color("285282"))
		var w := 220.*60./(480-p.y)
		draw_colored_polygon(PackedVector2Array([p,p+Vector2(w,60),p+Vector2(13,42),p+Vector2(-12,83),p+Vector2(-21,51),p+Vector2(-w,60)]),Color("d4f5ff"))
	for layer in 3:
		for i in 48:
			triangle(i*10,450,23,100-layer*24+rng.randf_range(-10,26),Color("326493").darkened(layer*.19))
	draw_circle(Vector2(145,1060),645,Color("c5eeff"))
	draw_rect(Rect2(155,377,120,59),Color("723c43"))
	triangle(215,378,62,47,Color("482b44"))
	for i in 2:
		for j in 2:
			for k in 2:
				draw_rect(Rect2(172+61*i+j*14,393+k*15,11,12),Color("ffcf68"))
	for side in [-1,1]:
		draw_line(Vector2(215,330),Vector2(215+side*78,386),Color("172447"),18,true)
		draw_line(Vector2(215,321),Vector2(215+side*78,377),Color.WHITE,12,true)
	for x in [9,74,340,408]:
		var h := 212 if x in [9,408] else 135
		for i in 4:
			var y := 460-h*.6+i*h*.21
			var w := h*(.14+i*.046)
			triangle(x,y,w,h*.41,Color("113458"))
			triangle(x,y-15,w*.84,h*.41-15,Color("77bce1"))
	draw_circle(Vector2(323,1190),740,Color("3974a2"))
	draw_circle(Vector2(51,1190),732,Color("173c65"))
	for i in 300:
		draw_circle(Vector2(rng.randf_range(0,430),rng.randf_range(0,620)),rng.randf_range(.45,2.),Color(1,1,1,rng.randf_range(.23,.94)))
