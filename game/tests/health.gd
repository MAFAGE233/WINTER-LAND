extends SceneTree
const Server = preload("res://scripts/server/server.gd")

func _initialize() -> void:
	var sim := Server.new()
	var room := Server.Match.new()
	room.mode = "city"
	room.phase = "city"
	var player := Server.Guest.new()
	player.body.reset(Vector3(0,0,13),false)
	room.members.append(2)
	sim.guests[2] = player
	sim.damage(player,20,12)
	assert(player.hp==80)
	for i in 180:
		sim.tick += 1
		sim.simulate(room)
	assert(player.hp==100)
	sim.damage(player,50,0)
	sim.damage(player,50,0)
	assert(player.hp==0 and player.freeze==75)
	for i in 75:
		sim.tick += 1
		sim.simulate(room)
	assert(player.hp==100 and player.freeze==0)
	sim.free()
	print("PASS health damage, recovery and thaw")
	quit()
