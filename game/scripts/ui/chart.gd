extends Control

const Terrain = preload("res://scripts/ui/terrain.gd")
const Layout = preload("res://scripts/gameplay/layout.gd")
const INK := Color("102b4b")
const SUN := Color("ffc849")
var surface := Terrain.new()
var host: Node
var full := false
var focus_point := Vector2.ZERO
var unit := 1.
var destination := Vector2.INF
var checkpoints: Array[Vector2] = []
var stage := 0
var race_time := 0.
var vehicle := 0
var best := 0.
var others := {}
var marker_positions := {}

func setup(client: Node) -> void:
	host = client
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(surface)
	surface.mouse_filter = MOUSE_FILTER_IGNORE
	surface.show_behind_parent = true

func t(ru: String,en: String) -> String:
	return host.t(ru,en)

func player() -> Vector2:
	return Vector2(host.view.body.p.x,host.view.body.p.z)

func reset() -> void:
	destination = Vector2.INF
	checkpoints.clear()
	stage = 0

func mark(p: Vector2) -> void:
	reset()
	destination = p.clamp(Vector2.ONE*-247,Vector2.ONE*247)

func race(kind: int) -> void:
	if not host.view.mount(kind):
		host.ui.say(t("Нужно свободное место в городе","Find an open spot in town"))
		return
	reset()
	vehicle = kind
	race_time = 0.
	best = host.api.config.get_value("game","record"+str(kind),0.)
	if kind==1:
		checkpoints.assign([Vector2(0,55),Vector2(0,161),Vector2(0,65),Vector2(0,34)])
	else:
		var lake := Layout.LAKE
		checkpoints.assign([lake+Vector2(-19,0),lake+Vector2(0,-19),lake+Vector2(19,0),lake+Vector2(0,19),lake+Vector2(-19,0)])
	destination = checkpoints[0]
	host.resume()

func advance(dt: float) -> void:
	if host.view.world.arena or not host.view.playing:
		reset()
		return
	if destination==Vector2.INF: return
	if not checkpoints.is_empty(): race_time += dt
	if player().distance_to(destination)>5.: return
	if checkpoints.is_empty():
		host.ui.say(t("Вы у цели","Destination reached"))
		reset()
	elif host.view.body.ride==vehicle:
		stage += 1
		if stage==checkpoints.size():
			var record := best==0. or race_time<best
			if record: host.save("record"+str(vehicle),race_time)
			host.ui.say((t("Новый рекорд","New record") if record else t("Финиш","Finish"))+"   %.1f s" % race_time)
			reset()
		else: destination = checkpoints[stage]

func present(big: bool,zoom: float,pan: Vector2) -> void:
	full = big
	var arena: bool = host.view.world.arena
	if surface.arena!=arena:
		surface.arena = arena
		surface.queue_redraw()
	unit = minf(size.y-60,size.x-320)/(Layout.ARENA_SPAN if arena else Layout.WORLD_SPAN)*zoom if big else (5. if arena else 2.15)
	focus_point = (size/2+Vector2(74,0)+pan) if big else size/2-player()*unit
	surface.scale = Vector2.ONE*unit
	surface.position = focus_point
	others.clear()
	if host.view.online:
		if not arena:
			for id: int in host.wire.radar:
				if host.wire.roster.has(id): others[id] = host.wire.radar[id]
		var actors: Dictionary = host.view.state.get("players",{})
		for id: int in actors:
			var p: Vector3 = actors[id][0]
			others[id] = Vector2(p.x,p.z)
		others.erase(multiplayer.get_unique_id())
	queue_redraw()

func to_world(pos: Vector2) -> Vector2:
	for id: int in marker_positions:
		if marker_positions[id].distance_to(pos)<12 and others.has(id): return others[id]
	return (pos-focus_point)/unit

func label_at(p: Vector2,s: String,bg: Color,fg := Color.WHITE) -> void:
	var w: float = host.ui.bold.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+22
	var st := StyleBoxFlat.new()
	st.set_corner_radius_all(10)
	st.bg_color = bg
	draw_style_box(st,Rect2(p-Vector2(w*.5,14),Vector2(w,28)))
	draw_string(host.ui.bold,p+Vector2(-w*.5,5),s,HORIZONTAL_ALIGNMENT_CENTER,w,15,fg)

func _draw() -> void:
	var here := focus_point+player()*unit
	if host.view.world.arena:
		for tower in host.view.world.beacons:
			draw_circle(focus_point+Vector2(tower.position.x,tower.position.z)*unit,8,tower.material_override.albedo_color)
	elif full:
		label_at(focus_point+Layout.LAKE*unit+Vector2(55,-16),t("Каток","Rink"),Color("146581"))
		label_at(focus_point+Vector2(-56,-31),t("Площадь","Plaza"),INK)
		for i in Layout.CENTRES.size():
			var p: Vector2 = focus_point+Layout.CENTRES[i]*unit
			var villages := ["Сосновый","Заречье","Северный","Сугробы","Западный","Восточный","Южный","Полярный"] if not host.ui.english else ["Pines","Riverside","North","Snowdrift","West","East","South","Polar"]
			label_at(p+Vector2(0,-17*unit-15),villages[i],Color("365a70de"))
	if destination!=Vector2.INF:
		var to := focus_point+destination*unit
		if not full:
			var offset := to-here
			to = here+offset/maxf(1.,maxf(absf(offset.x)/(size.x*.5-16),absf(offset.y)/(size.y*.5-29)))
		draw_dashed_line(here,to,Color("d54473"),3,7,true,true)
		draw_line(to,to-Vector2(0,13),Color("cd255a"),4,true)
		draw_circle(to-Vector2(0,13),11,Color("dc3769"))
		draw_circle(to-Vector2(0,13),5,Color.WHITE)
		if full: label_at(to-Vector2(0,48),t("%d м","%d m") % roundi(destination.distance_to(player())),Color("bd2458"))
	var used := [here]
	marker_positions.clear()
	for id: int in others:
		var origin: Vector2 = focus_point+others[id]*unit
		var pos := origin
		for i in 48:
			var occupied := false
			for prev: Vector2 in used:
				if pos.distance_squared_to(prev)<440.:
					occupied = true
					break
			if not occupied: break
			pos = origin+Vector2.RIGHT.rotated(i*2.4)*sqrt(i+1.)*16
		used.append(pos)
		if origin!=pos: draw_line(origin,pos,Color("037563"),1.4,true)
		marker_positions[id] = pos
		draw_circle(pos,8,Color.WHITE)
		draw_circle(pos,6,Color("0ca47d"))
		if full and ((others.size()<=6 and origin==pos) or pos.distance_to(get_local_mouse_position())<20):
			label_at(pos-Vector2(0,22),host.wire.roster.get(id,[str(id)])[0],INK)
	draw_circle(here,17,Color("2353b836"))
	draw_circle(here,12,Color.WHITE)
	draw_set_transform(here,-host.c.yaw)
	draw_colored_polygon(PackedVector2Array([Vector2(0,-13),Vector2(10,9),Vector2(0,5),Vector2(-10,9)]),Color("1755cb"))
	draw_set_transform(Vector2.ZERO)
