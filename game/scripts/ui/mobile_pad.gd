extends Control

const GOLD := Color("ffd16e")
const ICE := Color("ecfaff")
const NIGHT := Color("0a1c37")
const LABELS := ["Движение","Бег","Присесть","Прыжок","Действие","Камера","Игры","Меню"]
const EN := ["Move","Run","Crouch","Jump","Action","View","Games","Menu"]
var host: Node
var layout: Array = []
var selected := 4
var fingers := {}
var drag_id := -1
var offset := Vector2.ZERO
var saved: Array = []
var inset := 12.
var mode := ""
var last_state := []

func setup(client: Node) -> void:
	host = client
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(sync)
	saved = host.api.config.get_value("game","pad07",[])
	sync()

func defaults() -> Array:
	var result := []
	for v: Vector3 in [Vector3(146,125,83),Vector3(-315,172,42),Vector3(-210,91,41),Vector3(-87,93,51),Vector3(-134,231,62),Vector3(-280,285,38),Vector3(-391,284,38),Vector3(-70,388,37)]:
		result.append(Vector3((v.x if v.x>0 else size.x+v.x-maxf(0.,inset-30.))/size.x,1.-v.y/size.y,v.z))
	return result

func sync() -> void:
	if not host or size.x<=0: return
	if host.ui.mobile:
		var safe := DisplayServer.get_display_safe_area()
		var width := DisplayServer.screen_get_size().x
		inset = maxf(safe.position.x,width-safe.end.x)*size.x/maxi(width,1)+12.
	layout = saved.duplicate() if saved.size()==8 else defaults()
	for i in layout.size(): place(i,centre(i),layout[i].z)
	for i in layout.size():
		if blocked(i):
			layout = defaults()
			for j in layout.size(): place(j,centre(j),layout[j].z)
			break
	queue_redraw()

func centre(i: int) -> Vector2:
	var v: Vector3 = layout[i]
	return Vector2(v.x,v.y)*size

func place(i: int,p: Vector2,r: float) -> void:
	var margin := Vector2(inset,18)+Vector2.ONE*r
	p = p.clamp(margin,size-margin)
	layout[i] = Vector3(p.x/size.x,p.y/size.y,r)
	if i==0:
		host.c.center = p
		host.c.radius = r

func blocked(i: int) -> bool:
	var p := centre(i)
	var r: float = layout[i].z
	for j in layout.size():
		if i!=j and p.distance_to(centre(j))<r+layout[j].z+4.: return true
	for rect: Rect2 in [Rect2(18,12,474,90),Rect2(size.x-360,0,360,211),Rect2(26,size.y-382,220,155),Rect2(size.x*.5-251,size.y-80,502,60),toolbar()]:
		if rect.grow(r+2.).has_point(p): return true
	return false

func adjust(p: Vector2,r: float) -> void:
	var old: Vector3 = layout[selected]
	var pos := centre(selected)
	place(selected,p,clampf(r,55. if selected==0 else 30.,115. if selected==0 else 78.))
	if blocked(selected): place(selected,pos,old.z)
	queue_redraw()

func edit_layout() -> void:
	host.show_page("layout")
	host.ui.pane.hide()
	host.ui.shade.hide()
	sync()
	refresh()

func finish(commit: bool) -> void:
	if commit:
		saved = layout.duplicate()
		host.save("pad07",saved)
	sync()
	host.settings()
	refresh()

func _process(_dt: float) -> void:
	refresh()

func refresh() -> void:
	if not host: return
	if mode!=host.screen:
		mode = host.screen
		fingers.clear()
		drag_id = -1
		visible = host.c.touch and mode in ["play","layout"]
		queue_redraw()
	if visible:
		var state := [host.c.run,host.c.squat,host.c.move,host.view.phase,host.view.first,host.view.body.ride,host.view.nearest()]
		if state!=last_state:
			last_state = state
			queue_redraw()

func toolbar() -> Rect2:
	return Rect2(size.x*.5-344,18,688,126)

func pointer(e: InputEvent) -> bool:
	if not host or not host.c.touch or host.screen not in ["play","layout"]: return false
	var editing: bool = host.screen=="layout"
	if editing and e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		finish(false)
		return true
	var touch := e is InputEventScreenTouch or e is InputEventScreenDrag
	if not touch and not (e is InputEventMouseButton or e is InputEventMouseMotion): return false
	if not touch and (host.ui.mobile or e.device==InputEvent.DEVICE_ID_EMULATION): return false
	var id: int = e.index if touch else 1000
	var p: Vector2 = e.position
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if editing and id==drag_id: adjust(p+offset,layout[selected].z)
		return editing or fingers.has(id)
	if not e.pressed:
		if drag_id==id: drag_id = -1
		var used := fingers.erase(id)
		queue_redraw()
		return editing or used
	if editing and toolbar().has_point(p):
		var q := p-toolbar().position
		if q.y>62.:
			if q.x<74: adjust(centre(selected),layout[selected].z-5.)
			elif q.x<148: adjust(centre(selected),layout[selected].z+5.)
			elif q.x<324:
				layout = defaults()
				for j in layout.size(): place(j,centre(j),layout[j].z)
			elif q.x<488: finish(false)
			else: finish(true)
		queue_redraw()
		return true
	for i in range(0 if editing else 1,layout.size()):
		if not editing and i==6 and host.view.phase!="city": continue
		if p.distance_to(centre(i))>layout[i].z: continue
		if editing:
			selected = i
			drag_id = id
			offset = centre(i)-p
		else:
			fingers[id] = i
			match i:
				1: host.c.run = not host.c.run
				2: host.c.squat = not host.c.squat
				3: host.c.jump = true
				4: host.action("use")
				5: host.action("pov")
				6: host.modes()
				7: host.pause()
		queue_redraw()
		return true
	return editing

func caption(rect: Rect2,s: String,ink: Color,font_size := 18) -> void:
	draw_string(host.ui.bold,rect.position+Vector2(0,rect.size.y*.5+font_size*.34),s,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,font_size,ink)

func panel(rect: Rect2,fill: Color,r: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(r)
	draw_style_box(style,rect)

func _draw() -> void:
	if layout.size()!=8 or not visible: return
	var editing := mode=="layout"
	if editing:
		draw_rect(Rect2(Vector2.ZERO,size),Color("04163188"))
		for area: Rect2 in [Rect2(26,size.y-382,220,155),Rect2(size.x*.5-251,size.y-80,502,60),Rect2(size.x-360,0,360,211)]:
			panel(area,Color("061a3644"),20)
		var bar := toolbar()
		panel(bar,Color("091e39f5"),22)
		var title: String = EN[selected] if host.ui.english else LABELS[selected]
		caption(Rect2(bar.position+Vector2(15,9),Vector2(235,46)),title+"   ·   "+str(int(layout[selected].z*2))+" px",GOLD,20)
		caption(Rect2(bar.position+Vector2(250,9),Vector2(416,46)),host.t("Перетащите кнопку на новое место","Drag a button to move it"),ICE)
		var x := 12.
		var labels := ["−","+",host.t("Сбросить","Reset"),host.t("Отмена","Cancel"),host.t("Сохранить","Save")]
		for j in labels.size():
			var w: float = [60,60,165,155,182][j]
			var box := Rect2(bar.position+Vector2(x,64),Vector2(w,49))
			panel(box,GOLD if j==4 else Color("204565"),13)
			caption(box,labels[j],NIGHT if j==4 else ICE,25 if j<2 else 18)
			x += w+10
	for i in layout.size():
		if i==6 and not editing and host.view.phase!="city": continue
		var p := centre(i)
		var r: float = layout[i].z
		var active: bool = selected==i if editing else (i in fingers.values() or (i==1 and host.c.run) or (i==2 and host.c.squat))
		var gold := active or (i==4 and not editing)
		draw_circle(p+Vector2(0,3),r+2,Color("07183244"),true,-1,true)
		draw_circle(p,r,Color("ffcc66ef") if gold else Color("0a234491"),true,-1,true)
		draw_arc(p,r,0,TAU,80,GOLD if gold else Color("cceaffb0"),2,true)
		if active: draw_arc(p,r+5.,0,TAU,80,GOLD,2,true)
		if i==0:
			draw_circle(p+host.c.move*r*.61,r*.38,ICE,true,-1,true)
			continue
		draw_set_transform(p,0.,Vector2.ONE*r/44.)
		icon(i,NIGHT if gold else ICE)
		draw_set_transform(Vector2.ZERO)

func stroke(points: Array,color: Color) -> void:
	var path := PackedVector2Array()
	for i in range(0,points.size(),2): path.append(Vector2(points[i],points[i+1]))
	draw_polyline(path,color,3.8,true)

func icon(i: int,color: Color) -> void:
	match i:
		1,2:
			var y := 0 if i==1 else 8
			draw_circle(Vector2(8,-17+y),5.,color,true,-1,true)
			stroke([-15,-1+y,-8,-9+y,3,-7+y,10,1+y,17,-2+y],color)
			stroke([3,-7+y,-4,4+y,-11,13,-21,9] if i==1 else [3,0,-8,12,-14,18,0,18],color)
			stroke([-4,4,6,9,10,20] if i==1 else [-8,12,10,8,13,19],color)
		3:
			stroke([-16,-3,0,-19,16,-3],color)
			stroke([0,-19,0,13],color)
			stroke([-15,19,15,19],color)
		4:
			if host.view.body.ride or host.view.nearest() or host.view.world.rescue:
				stroke([0,-17,16,-17,16,17,0,17],color)
				stroke([-9,-9,0,0,-9,9],color)
				stroke([-20,0,0,0],color)
			else:
				draw_circle(Vector2(5,-4),13,color,true,-1,true)
				draw_circle(Vector2(9,-9),3,GOLD,true,-1,true)
				stroke([-19,6,-13,0],color)
				stroke([-14,17,-6,9],color)
				stroke([-3,20,3,14],color)
		5:
			stroke([-21,0,-12,-9,0,-13,12,-9,21,0,12,9,0,13,-12,9,-21,0],color)
			draw_circle(Vector2.ZERO,6,color,true,-1,true)
		6:
			stroke([-21,9,-17,-9,-11,-13,11,-13,17,-9,21,9,17,14,9,8,-9,8,-17,14,-21,9],color)
			stroke([-13,-3,-5,-3],color)
			stroke([-9,-7,-9,1],color)
			draw_circle(Vector2(7,0),2.6,color)
			draw_circle(Vector2(12,-5),2.6,color)
		7:
			for x in [-13,0,13]: draw_circle(Vector2(x,0),3.7,color,true,-1,true)
