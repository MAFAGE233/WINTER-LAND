extends Node3D
const Shapes = preload("res://scripts/core/shapes.gd")
const CREAM := "fff3cf"
const RUBBER := "192339"
const RED := "d93543"
const WOOD := "855039"
const HIDE := "b56b3c"
var s := Shapes.new(self)
var parts: Array[Node3D] = []
var car := false
var speed := 0.
var time := 0.

func model(type: int) -> void:
	car = type==1
	if car: automobile()
	else: reindeer()
	s.flush()

func automobile() -> void:
	s.part("box",Vector3(0,.61,0),Vector3(1.86,.52,3.46),RED)
	s.part("box",Vector3(0,.89,1.04),Vector3(1.79,.19,1.17),"f15250")
	s.part("box",Vector3(0,.9,-1.37),Vector3(1.79,.21,.6),RED)
	s.part("box",Vector3(0,.89,0),Vector3(1.42,.09,1.48),"462d38")
	s.part("box",Vector3(0,1.31,.61),Vector3(1.7,.67,.07),"508998",Vector3(-.25,0,0))
	s.part("box",Vector3(0,1.64,.53),Vector3(1.78,.07,.095),CREAM)
	s.part("box",Vector3(0,.65,1.753),Vector3(.88,.28,.05),RUBBER)
	for i in 6:
		s.part("box",Vector3(i*.14-.35,.65,1.79),Vector3(.057,.25,.044),CREAM)
	for side in [-1,1]:
		s.part("box",Vector3(.85*side,1.,-.24),Vector3(.17,.28,1.67),RED)
		s.part("box",Vector3(0,.396,1.75*side),Vector3(1.98,.14,.17),CREAM)
		s.part("box",Vector3(.67*side,.684,-1.753),Vector3(.35,.22,.07),"+ff402a")
		s.part("ball",Vector3(.67*side,.707,1.757),Vector3(.32,.32,.16),"+ffce75")
		s.part("box",Vector3(.83*side,1.33,.61),Vector3(.076,.7,.1),CREAM,Vector3(-.25,0,0))
		s.part("box",Vector3(.43*side,1.23,-.76),Vector3(.74,.87,.23),"572e35",Vector3(-.1,0,0))
		for z in [-1.12,1.12]:
			var wheel := Node3D.new()
			add_child(wheel)
			wheel.position = Vector3(.92*side,.375,z)
			parts.append(wheel)
			var w := Shapes.new(wheel,true)
			w.part("1",Vector3.ZERO,Vector3(.75,.29,.75),RUBBER,Vector3(0,0,PI/2))
			w.part("1",Vector3(.151*side,0,0),Vector3(.39,.04,.39),CREAM,Vector3(0,0,PI/2))
			w.part("box",Vector3(.178*side,0,0),Vector3(.02,.36,.069),RED)

func reindeer() -> void:
	s.part("ball",Vector3(0,1.13,0),Vector3(.86,.86,1.84),HIDE)
	s.part("ball",Vector3(0,1.13,-.86),Vector3(.37,.31,.48),CREAM)
	s.part("0.61",Vector3(0,1.64,.74),Vector3(.69,1.07,.69),HIDE,Vector3(.38,0,0))
	s.part("1",Vector3(0,1.73,.78),Vector3(.59,.19,.59),RED,Vector3(.38,0,0))
	s.part("ball",Vector3(0,2.13,1.02),Vector3(.66,.7,.81),HIDE)
	s.part("ball",Vector3(0,2.02,1.34),Vector3(.56,.39,.45),CREAM)
	s.part("ball",Vector3(0,2.1,1.538),Vector3.ONE*.2,"+e42225")
	s.part("box",Vector3(0,1.505,-.12),Vector3(.74,.17,.81),RED)
	for side in [-1,1]:
		s.part("ball",Vector3(.405*side,2.32,.93),Vector3(.42,.18,.19),WOOD,Vector3(0,0,.4*side))
		s.part("ball",Vector3(.25*side,2.19,1.23),Vector3(.11,.14,.1),RUBBER)
		s.part("ball",Vector3(.21*side,1.67,.996),Vector3.ONE*.13,"+ffbc35")
		s.part("0.5",Vector3(.41*side,2.72,.92),Vector3(.146,1.03,.14),CREAM,Vector3(-.1,0,-.52*side))
		for j in 2:
			s.part("0.25",Vector3((.34+.14*j)*side,2.81+.18*j,.95),Vector3(.115,.47,.12),CREAM,Vector3(.34,0,.21*side))
		for front in [-1,1]:
			var leg := Node3D.new()
			add_child(leg)
			leg.position = Vector3(.249*side,1.07,.56*front)
			parts.append(leg)
			var l := Shapes.new(leg,true)
			l.part("1.45",Vector3(0,-.439,0),Vector3(.15,.96,.16),WOOD)
			l.part("0.85",Vector3(0,-.968,.02),Vector3(.22,.2,.26),RUBBER)

func _process(dt: float) -> void:
	time += dt*speed
	for i in parts.size():
		if car: parts[i].rotation.x = time*2.7
		else: parts[i].rotation.x = sin(time*1.35)*minf(.58,speed*.08)*(1 if i in [0,3] else -1)
