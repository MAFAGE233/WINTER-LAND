extends RefCounted

func run(client: Node) -> void:
	var v: Node = client.view
	var c: Control = v.controls
	var body := preload("res://scripts/player/motion.gd").new()
	body.reset(Vector3(4.9,0,14.4),false)
	var height := body.Snow.height(body.p)
	assert(height>1. and height-body.p.y>.32 and body.grounded())
	var base := body.p.y
	body.flags = 2
	body.step()
	assert(not body.grounded() and body.p.y>base)
	for i in 30: body.step()
	assert(body.grounded() and body.change_ride(1) and body.p.y>base)
	assert(body.Snow.height(Vector3(70,0,-38))==0. and body.Snow.height(Vector3(0,0,91))==0.)
	print("PASS snow depth, jump, landing, ride, lake and road")
	client.walk()
	await client.get_tree().create_timer(.2).timeout
	assert(client.screen=="loading" and not client.ready_button.disabled)
	client.resume()
	var start: Vector3 = v.body.p
	if c.touch:
		var pad: Control = client.pad
		pad.edit_layout()
		pad.saved = []
		pad.sync()
		for i in 8: assert(not pad.blocked(i))
		var tap := InputEventScreenTouch.new()
		tap.position = pad.centre(4)
		tap.pressed = true
		pad.pointer(tap)
		var slide := InputEventScreenDrag.new()
		slide.position = Vector2(622,380)
		pad.pointer(slide)
		tap.pressed = false
		pad.pointer(tap)
		pad.adjust(slide.position,67.)
		pad.finish(true)
		pad.edit_layout()
		assert(pad.centre(4).distance_to(slide.position)<1. and pad.layout[4].z==67.)
		assert(client.api.config.get_value("game","pad07")==pad.layout)
		pad.adjust(Vector2(555,320),55.)
		pad.finish(false)
		assert(pad.layout[4].z==67.)
		client.resume()
		tap.pressed = true
		tap.position = pad.centre(1)
		pad.pointer(tap)
		assert(c.run)
		pad.pointer(tap)
		tap.pressed = false
		pad.pointer(tap)
		print("PASS mobile pad drag, resize, save, cancel and sprint")
	press(c,0,c.center)
	press(c,1,Vector2(730,400))
	drag(c,0,c.center+Vector2(0,-70),Vector2(0,-70))
	drag(c,1,Vector2(780,400),Vector2(50,0))
	await client.get_tree().create_timer(.7).timeout
	assert(v.world.powder.ink.get_data().count(0)<512*512)
	assert(start.distance_to(v.body.p)>1. and c.yaw<0)
	press(c,0,c.center,false)
	press(c,1,Vector2(780,400),false)
	assert(c.move==Vector2.ZERO)
	client.action("pov")
	await client.get_tree().create_timer(.16).timeout
	assert(v.first and not v.hero.visible and v.arm.spring_length==0.)
	client.action("throw")
	await client.get_tree().create_timer(.1).timeout
	assert(v.spheres.size()>0)
	client.action("pov")
	client.action("store")
	assert(client.screen=="store")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		event.position = client.overlay.boxes[0].get_center()
		client.overlay.pointer(event)
		event.pressed = false
		event.position = client.overlay.boxes[19].get_center()
		client.overlay.pointer(event)
		print("DRAG ",client.overlay.slots[19])
	else: client.overlay.swap(0,19)
	assert(client.overlay.slots[19]=="snow")
	client.overlay.swap(19,0)
	client.overlay.use(1)
	await client.get_tree().create_timer(.2).timeout
	assert(v.hero.mount==1 and v.hero.visible)
	client.ride(2)
	await client.get_tree().create_timer(.2).timeout
	assert(v.hero.mount==2)
	client.ride(0)
	client.action("map")
	assert(client.screen=="map")
	await client.get_tree().process_frame
	# Wait for the resized full-screen chart to receive its new projection.
	await client.get_tree().process_frame
	await client.get_tree().process_frame
	var map_button := InputEventMouseButton.new()
	map_button.button_index = MOUSE_BUTTON_LEFT
	map_button.position = client.overlay.size*.5
	map_button.pressed = true
	client.overlay.pointer(map_button)
	map_button.pressed = false
	client.overlay.pointer(map_button)
	var destination: Vector2 = client.overlay.chart.destination
	assert(destination.is_finite())
	map_button.pressed = true
	client.overlay.pointer(map_button)
	var motion := InputEventMouseMotion.new()
	motion.position = map_button.position+Vector2(50,0)
	motion.relative = Vector2(50,0)
	client.overlay.pointer(motion)
	map_button.position = motion.position
	map_button.pressed = false
	client.overlay.pointer(map_button)
	assert(destination==client.overlay.chart.destination and client.overlay.pan.x>0)
	client.overlay.chart.reset()
	print("PASS map pin and drag")
	client.resume()
	for kind in [1,2]:
		v.body.reset(Vector3(0,0,14),false)
		client.overlay.chart.race(kind)
		assert(v.body.ride==kind)
		var route: Array = client.overlay.chart.checkpoints.duplicate()
		assert(route.size()==3+kind)
		for p: Vector2 in route:
			v.body.p = Vector3(p.x,0,p.y)
			client.overlay.chart.advance(1.)
		assert(client.overlay.chart.destination==Vector2.INF)
		assert(client.api.config.get_value("game","record"+str(kind),0.)>0.)
	print("PASS time trials and records")
	client.ride(0)
	v.build(true,true)
	v.world.light_beacons(3)
	assert(v.world.beacons.size()==4)
	await client.get_tree().create_timer(.4).timeout
	print("PASS controls, loading, first person, snow, inventory, car, deer, map, beacons")
	client.get_tree().quit()

func press(c: Control,index: int,p: Vector2,down := true) -> void:
	var e := InputEventScreenTouch.new()
	e.pressed = down
	e.index = index
	e.position = p
	c._unhandled_input(e)

func drag(c: Control,index: int,p: Vector2,d: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = p
	e.relative = d
	c._unhandled_input(e)
