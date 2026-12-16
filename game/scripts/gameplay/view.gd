extends Node3D
const World = preload("res://scripts/gameplay/world.gd")
const Hero = preload("res://scripts/player/hero.gd")
const Motion = preload("res://scripts/player/motion.gd")
const Wire = preload("res://scripts/networking/wire.gd")
const Layout = preload("res://scripts/gameplay/layout.gd")
const Controls = preload("res://scripts/ui/controls.gd")
const Shapes = preload("res://scripts/core/shapes.gd")
const COLORS := {"orange":"ff792d","rose":"f34277","blue":"2877df","mint":"1cc89d"}
var world: World
var hero := Hero.new()
var body := Motion.new()
var arm := SpringArm3D.new()
var camera := Camera3D.new()
var controls := Controls.new()
var wire: Wire
var playing := false
var online := false
var state := {}
var avatars := {}
var history: Array[Array] = []
var seq := 0
var fov := 65.
var snowfall := true
var quality := 3
var first := false
var local_balls: Array[Dictionary] = []
var next_throw := 0.
var spheres: Array[MeshInstance3D] = []
var phase := ""
var correction := Vector3.ZERO
var last_packet := 0
var started := 0.
signal changed
signal lost

func _ready() -> void:
	add_child(hero)
	add_child(arm)
	arm.spring_length = 5.3
	arm.margin = .25
	arm.add_child(camera)

	build(false)
	menu()

func build(battle: bool,dark := false) -> void:
	if world:
		remove_child(world)
		world.queue_free()
	world = World.new()
	add_child(world)
	world.build(battle,dark)
	world.quality(quality)
	world.snow.emitting = snowfall
	for n: Node in avatars.values(): n.queue_free()
	avatars.clear()

func menu() -> void:
	playing = false
	online = false
	state.clear()
	phase = ""
	history.clear()
	if world.arena: build(false)
	for n: Node in avatars.values(): n.queue_free()
	avatars.clear()
	for ball in spheres: ball.hide()
	local_balls.clear()
	first = false
	hero.show()
	hero.mounted(0,0.)
	hero.position = Vector3(1.58,0,13.47)
	hero.rotation.y = -.48
	hero.dress(Hero.Closet.SHOW)
	hero.smoking = false
	hero.moving = false
	hero.crouch = false
	hero.airborne = false
	hero.dancing = false
	arm.spring_length = 0.
	arm.position = Vector3(0,1.53,17.55)
	arm.rotation = Vector3(.045,0,0)
	camera.fov = 52
	hero.reset_physics_interpolation()
	arm.reset_physics_interpolation()

func start(net: bool) -> void:
	playing = true
	online = net
	first = false
	last_packet = Time.get_ticks_msec()
	arm.spring_length = 5.65
	camera.fov = 65
	controls.yaw = 0.
	controls.pitch = -.21
	controls.dance = false
	body.reset(Vector3(0,0,14),false)
	hero.position = body.p
	arm.position = body.p+Vector3.UP*1.52
	hero.reset_physics_interpolation()
	arm.reset_physics_interpolation()
	phase = "city"

func toggle_pov() -> void:
	first = not first
	hero.visible = not first
	controls.pitch = -.03 if first else -.21
	arm.reset_physics_interpolation()

func nearest() -> int:
	if body.arena: return 0
	for i in Layout.STANDS.size():
		if Vector2(body.p.x,body.p.z).distance_to(Layout.STANDS[i])<3.: return i+1
	return 0

func mount(kind: int) -> bool:
	if body.arena: return false
	if not Layout.fits(body.p,kind,body.walls) or not body.grounded(): return false
	controls.dance = false
	if online:
		wire.action("ride",str(kind))
		return true
	return body.change_ride(kind)

func snowball() -> void:
	if body.ride or started<next_throw: return
	next_throw = started+.48
	if online: wire.action("throw")
	else:
		local_balls.append({"pos":body.p+Vector3.UP*1.1,"dir":Vector3.FORWARD.rotated(Vector3.UP,controls.yaw),"until":started+1.35})

func draw_balls(points: PackedVector3Array,styles := PackedStringArray()) -> void:
	var s := Shapes.new(self,true)
	while spheres.size()<points.size(): spheres.append(s.part("ball",Vector3.ZERO,Vector3.ONE*.43,"+e5faff"))
	for i in spheres.size():
		spheres[i].visible = i<points.size()
		if spheres[i].visible:
			var delta_p := spheres[i].position-points[i]
			spheres[i].position = points[i]
			var id: String = styles[i] if i<styles.size() else ("" if online else hero.look.get("cast",""))
			if spheres[i].get_meta("style","none")!=id:
				spheres[i].set_meta("style",id)
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(Hero.Closet.paint(id,"dbf8ff"))
				mat.emission_enabled = true
				mat.emission = mat.albedo_color
				mat.emission_energy_multiplier = .66
				spheres[i].material_override = mat
				if spheres[i].get_child_count()==0:
					var crystals := Shapes.new(spheres[i],true)
					for j in 6:
						crystals.part("box",Vector3.ZERO,Vector3.ONE*.2,"+ffffff")
				for shard: MeshInstance3D in spheres[i].get_children():
					shard.visible = id!=""
					shard.material_override = mat
			if id!="":
				var axis := delta_p.normalized()
				if axis.is_zero_approx(): axis = spheres[i].get_meta("axis",Vector3.BACK)
				spheres[i].set_meta("axis",axis)
				for shard: MeshInstance3D in spheres[i].get_children():
					var j := shard.get_index()
					var a := started*13.+j*2.15
					shard.position = axis*(.48+j*.39)+(axis.cross(Vector3.UP)*cos(a)+Vector3.UP*sin(a))*.3
					shard.rotation = Vector3(a,a,0)
					shard.scale = Vector3.ONE*(.28-.034*j)

func pose(person: Hero, v: Vector3, flags: int, yaw: float) -> void:
	var plane := Vector2(v.x,v.z)
	person.moving = plane.length()>.3
	person.crouch = bool(flags&4)
	person.dancing = bool(flags&8)
	person.airborne = absf(v.y)>.2
	var facing := atan2(v.x,v.z) if person.moving else yaw+PI
	person.rotation.y = lerp_angle(person.rotation.y,facing,.34)

func snapshot(data: Dictionary) -> void:
	if not online: return
	last_packet = Time.get_ticks_msec()
	var my_id := multiplayer.get_unique_id()
	var me: Array = data.players[my_id]
	var fresh: bool = state.is_empty() or data.mode!=state.mode
	state = data
	if fresh:
		var arena: bool = data.mode!="city"
		if arena!=world.arena or world.rescue!=(data.mode=="rescue"): build(arena,data.mode=="rescue")
		body.reset(me[0],arena)
		controls.yaw = PI if me[5]==2 else 0.
		history.clear()
		hero.position = body.p
		arm.position = body.p+Vector3.UP*1.52
		hero.reset_physics_interpolation()
		arm.reset_physics_interpolation()
	var old := body.p
	body.p = me[0]
	body.ride = me[10]
	body.spirit = world.rescue and me[5]==2
	body.v = me[1]
	while history.size() and history[0][0]<=data.ack: history.pop_front()
	if data.phase in ["city","play"] and (me[6]==0 or (data.phase=="city" and data.get("hp",100)>0)):
		for entry in history:
			body.callv("input",entry)
			body.step()
	correction += old-body.p
	if correction.length()>1.4 or fresh: correction = Vector3.ZERO
	if world.rescue: world.light_beacons(data.lit)
	for id: int in avatars.keys():
		if not data.players.has(id):
			avatars[id].queue_free()
			avatars.erase(id)
	for id: int in data.players:
		var a: Array = data.players[id]
		var person := hero
		if id!=my_id:
			if not avatars.has(id):
				var h := Hero.new()
				add_child(h)
				h.position = a[0]
				h.reset_physics_interpolation()
				avatars[id] = h
			person = avatars[id]
			pose(person,a[1],a[2],a[3])
		person.mounted(a[10],a[1].length(),world.rescue and a[5]==2)
		var row: Array = wire.roster.get(id,[])
		var dress: Dictionary = row[4] if row.size()>4 else {"body":"man","top":a[8]}
		if data.mode=="battle":
			dress = dress.duplicate()
			dress.top = "rose" if a[5]==1 else "blue"
		person.dress(dress)
		person.smoking = row.size()>6 and row[6]
	draw_balls(data.balls,data.get("styles",PackedStringArray()))
	if data.phase!=phase or fresh:
		phase = data.phase
		changed.emit()

func _physics_process(dt: float) -> void:
	started += dt
	if not playing:
		arm.rotation.y = .024*sin(started*.48)
		return
	if online and Time.get_ticks_msec()-last_packet>14500:
		online = false
		lost.emit()
		return
	seq += 1
	var dir := controls.direction()
	var flags := controls.keys()
	if online:
		if state.is_empty(): return
		if not phase in ["play","city"] or ((phase!="city" or state.get("hp",100)==0) and state.players[multiplayer.get_unique_id()][6]>0):
			flags = 0
			dir = Vector2.ZERO
		history.append([seq,dir,flags,controls.yaw])
		if history.size()>90: history.pop_front()
		wire.controls.rpc_id(1,seq,dir,flags,controls.yaw)
		for id: int in avatars:
			avatars[id].position = avatars[id].position.lerp(state.players[id][0],.46)
	if not online:
		var list := PackedVector3Array()
		for i in range(local_balls.size()-1,-1,-1):
			var ball := local_balls[i]
			ball.pos += ball.dir*dt*22
			if started>ball.until or ball.pos.y<=body.Snow.height(ball.pos): local_balls.remove_at(i)
			else: list.append(ball.pos)
		draw_balls(list)
		hero.mounted(body.ride,body.v.length())
	for i in world.stands.size():
		world.stands[i].visible = body.ride!=i+1
	body.input(seq,dir,flags,controls.yaw)
	body.step()
	correction *= .67
	hero.position = body.p+correction
	if world.powder: world.powder.trail(hero.position,body.ride,body.grounded(),dt)
	pose(hero,body.v,flags,controls.yaw)
	var lift: float = [0.,.55,1.][body.ride]
	arm.spring_length = 0. if first else (7.2 if body.ride else 5.65)
	camera.fov = fov+12. if first else fov
	arm.position = hero.position+Vector3.UP*(1.55+lift-(.41 if flags&4 else 0.))
	arm.rotation = Vector3(controls.pitch,controls.yaw,0)
	if world.powder and not first:
		for i in range(1,13):
			var length := arm.spring_length*i/12.
			var sample := arm.position+arm.basis.z*length
			if sample.y<body.Snow.height(sample)+.22:
				arm.spring_length = maxf(.2,length-arm.spring_length/12.)
				break
