extends RefCounted
# Звон полуночи. Четыре хранителя зажигают маяки, Морок гасит их.
const LIGHTS := [Vector2(-12,-12),Vector2(12,-12),Vector2(12,12),Vector2(-12,12)]
const START := [Vector3(0,0,-10),Vector3(-4,0,10),Vector3(4,0,10),Vector3(-8,0,7),Vector3(8,0,7)]
var lit := 0
var seals := [0,0,0,0]
var winner := 0

func use(g: RefCounted, members: Array[int], players: Dictionary, tick: int) -> void:
	if g.freeze>0 or g.cooldown>tick: return
	if g.team==1:
		for id in members:
			var friend: RefCounted = players[id]
			if friend.freeze>0 and g.body.p.distance_to(friend.body.p)<3.:
				friend.freeze = 0
				g.score += 2
				g.cooldown = tick+30
				return
		for i in LIGHTS.size():
			var lamp: Vector2 = LIGHTS[i]
			if g.body.p.distance_to(Vector3(lamp.x,0,lamp.y))<3. and not (lit & (1<<i)):
				lit |= 1<<i
				seals[i] = tick+450
				g.score += 3
				g.cooldown = tick+30
				return
	elif g.team==2:
		for id in members:
			var target: RefCounted = players[id]
			if target.team==1 and target.freeze==0 and target.body.p.distance_to(g.body.p)<3.2:
				target.freeze = 240
				g.score += 1
				g.cooldown = tick+75
				return
		for i in LIGHTS.size():
			var lamp: Vector2 = LIGHTS[i]
			if g.body.p.distance_to(Vector3(lamp.x,0,lamp.y))<3. and (lit & (1<<i)) and seals[i]<tick:
				lit &= ~(1<<i)
				g.cooldown = tick+120
				return

func update(members: Array[int], players: Dictionary, remaining: int) -> int:
	var awake := 0
	var spirit := false
	for id in members:
		var g: RefCounted = players[id]
		if g.team==2: spirit = true
		elif g.freeze<=0: awake += 1
	if lit==15 or not spirit: winner = 1
	elif awake==0 or remaining<=0: winner = 2
	return winner
