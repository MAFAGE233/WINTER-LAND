extends Control

const Layout = preload("res://scripts/gameplay/layout.gd")
const View = preload("res://scripts/gameplay/view.gd")
const GOLD := Color("ffce66")
const ICE := Color("a9d8f3")
const INK := Color("0b1c34")
const NIGHT := Color("07192ee6")
const WHITE := Color("f6fbff")
const MINT := Color("61f5c2")
const SIZE := 30
const Closet = preload("res://scripts/player/closet.gd")
var fitting := preload("res://scripts/ui/fitting.gd").new()
var department := 0
var inspect_item := ""
var product_page := 0
var host: Node
var view: View
var slots: Array = []
var selected := -1
var source := -1
var active := -1
var point := Vector2.ZERO
var hits: Array[Dictionary] = []
var boxes: Dictionary = {}
var input := LineEdit.new()
var logbox := RichTextLabel.new()
var feed := ""
var chat_age := 0.
var chart := preload("res://scripts/ui/chart.gd").new()
var mask := Panel.new()
var drag_origin := Vector2.ZERO
var dragged := false
var entered := 0.
var page_index := 0
var refresh_time := 0.
var animation: Tween
var zoom := 1.
var pan := Vector2.ZERO
var panning := false
var cache := {}
var star := preload("res://assets/icons/star.svg")

func t(ru: String,en: String) -> String:
	return host.t(ru,en)

func setup(client: Node) -> void:
	host = client
	view = host.view
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	mask.show_behind_parent = true
	mask.mouse_filter = MOUSE_FILTER_IGNORE
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(mask)
	mask.add_child(chart)
	chart.setup(client)
	chart.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fitting)
	fitting.hide()
	add_child(logbox)
	logbox.mouse_filter = MOUSE_FILTER_IGNORE
	logbox.add_theme_font_size_override("normal_font_size",17)
	logbox.add_theme_constant_override("outline_size",4)
	logbox.add_theme_color_override("font_outline_color",INK)
	logbox.scroll_following = true
	add_child(input)
	input.hide()
	input.max_length = 140
	input.add_theme_font_size_override("font_size",18)
	input.add_theme_stylebox_override("normal",host.ui.panel(INK))
	input.text_submitted.connect(host.send)

func coat() -> String:
	return host.gear().get("top","orange")

func owned() -> Array:
	if view.online: return host.api.profile.get("profile",{}).get("items",[])
	return host.offline_items

func equipped(id: String) -> bool:
	return Closet.ITEMS.has(id) and host.gear().get(Closet.ITEMS[id][0],"")==id

func key() -> String:
	if not view.online: return "slots_offline"
	var me: Array = view.state.get("players",{}).get(multiplayer.get_unique_id(),[])
	var nick: String = me[4] if me.size()>4 else host.api.account
	return "slots_"+(host.api.base+"/"+nick).sha256_text().left(16)

func sync_slots() -> void:
	var all := ["snow","car","deer"]+owned()
	slots = host.api.config.get_value("game",key(),["snow","car","deer","","","","","","",""]+owned()).duplicate()
	slots.resize(SIZE)
	for i in SIZE:
		if slots[i] in all: all.erase(slots[i])
		else: slots[i] = ""
	for item: String in all:
		var j := slots.find("",10)
		if j<0: j = slots.find("")
		if j>=0: slots[j] = item
	selected = -1
	source = -1
	active = -1

func item_name(id: String) -> String:
	if Closet.ITEMS.has(id): return Closet.ITEMS[id][4 if host.ui.english else 3]
	return {"snow":t("Снежок","Snowball"),"car":t("Кабриолет","Convertible"),"deer":t("Северный олень","Reindeer"),"orange":t("Мандарин","Orange"),"blue":t("Лагуна","Lagoon"),"rose":t("Сакура","Blossom"),"mint":t("Мята","Mint")}.get(id,"")

func use(i: int) -> void:
	if i<0 or i>=slots.size() or slots[i]=="": return
	active = i
	match slots[i]:
		"snow":
			host.resume()
			host.action("throw")
		"car","deer":
			var kind := 1 if slots[i]=="car" else 2
			host.ride(0 if view.body.ride==kind else kind)
		_: host.wear(slots[i],equipped(slots[i]))
	queue_redraw()

func swap(a: int,b: int) -> void:
	if a==b or slots[a]=="": return
	var old: String = slots[a]
	slots[a] = slots[b]
	slots[b] = old
	if active==a: active = b
	elif active==b: active = a
	host.save(key(),slots.duplicate())
	selected = -1
	queue_redraw()

func change() -> void:
	hits.clear()
	boxes.clear()
	input.hide()
	fitting.hide()
	inspect_item = ""
	input.release_focus()
	logbox.hide()
	visible = host.screen in ["play","store","shop","map","chat","pause","players","modes","results"]
	entered = 0.
	page_index = 0
	refresh_time = 0.
	mask.hide()
	if animation: animation.kill()
	modulate.a = 1.
	if visible and host.screen not in ["play","chat"]:
		modulate.a = .15
		animation = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		animation.tween_property(self,"modulate:a",1.,.24)
	if host.screen=="home": chart.reset()
	selected = -1
	source = -1
	panning = false
	if host.screen=="map":
		zoom = 1.
		pan = Vector2.ZERO
	queue_redraw()

func chat() -> void:
	host.c.active = false
	host.c.move = Vector2.ZERO
	host.c.pressed = false
	host.c.finger = -1
	host.c.look_id = -1
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	host.screen = "chat"
	change()
	input.text = ""
	input.placeholder_text = t("Сообщение…","Message…")
	input.show()
	input.grab_focus.call_deferred()

func _process(_dt: float) -> void:
	chart.advance(_dt)
	if not visible: return
	entered += _dt
	if host.screen=="players" and view.online:
		refresh_time -= _dt
		if refresh_time<=0:
			host.wire.action("directory")
			refresh_time = 1.5
	if host.screen in ["play","chat","map"]:
		var big: bool = host.screen=="map"
		var area := Rect2(Vector2.ZERO,size) if big else Rect2(26,size.y-(382 if host.c.touch else 191),220,155)
		if not mask.visible or mask.size!=area.size:
			mask.show()
			var frame := StyleBoxFlat.new()
			frame.set_corner_radius_all(0 if big else 21)
			mask.add_theme_stylebox_override("panel",frame)
			mask.size = area.size
		mask.position = area.position
		chart.present(big,zoom,pan)
	if host.screen in ["play","chat"]:
		chat_age += _dt
		var latest := "\n".join(host.chat)
		if latest!=feed:
			feed = latest
			chat_age = 0.
			logbox.text = latest
			logbox.scroll_to_line.call_deferred(maxi(0,logbox.get_line_count()-1))
		logbox.modulate.a = 1. if host.screen=="chat" else 1.-smoothstep(12.,14.,chat_age)
		logbox.visible = not host.muted and feed!="" and logbox.modulate.a>0.
	queue_redraw()

func box(r: Rect2,col: Color,rad := 12,edge := Color.TRANSPARENT) -> void:
	var k := [col,rad,edge]
	if not cache.has(k):
		var style := StyleBoxFlat.new()
		style.bg_color = col
		style.set_corner_radius_all(rad)
		style.set_border_width_all(2 if edge.a>0 else 0)
		style.border_color = edge
		cache[k] = style
	draw_style_box(cache[k],r)

func txt(s: String,x: float,y: float,px := 18,col := WHITE,w := -1.,center := false) -> void:
	draw_string(host.ui.bold,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,px,col)

func hit(r: Rect2,cb: Callable) -> void:
	hits.append({"r":r,"cb":cb})

func btn(r: Rect2,s: String,cb: Callable,primary := false,px := 18) -> void:
	var bg := GOLD if primary else Color("193a60f5")
	if r.has_point(get_local_mouse_position()):
		bg = bg.lightened(.18)
		r.position.y -= 2
	box(r,bg,12,Color("ffffff22"))
	txt(s,r.position.x,r.get_center().y+px*.35,px,INK if primary else WHITE,r.size.x,true)
	hit(r,cb)

func icon(id: String,p: Vector2,scale_factor := 1.) -> void:
	draw_set_transform(p,0,Vector2.ONE*scale_factor)
	match id:
		"snow":
			draw_circle(Vector2.ZERO,17,ICE)
			draw_circle(Vector2(-2,-3),14,WHITE)
			draw_circle(Vector2(5,-5),3,ICE)
		"car":
			box(Rect2(-13,-12,26,18),Color("ff404e"),6)
			box(Rect2(-9,-9,18,11),ICE,3)
			box(Rect2(-21,-3,42,14),Color("ff404e"),5)
			for x in [-12,12]:
				draw_circle(Vector2(x,10),6,INK)
				draw_circle(Vector2(x,10),3,WHITE)
		"deer":
			for x in [-1,1]:
				draw_line(Vector2(x*7,-6),Vector2(x*11,-21),GOLD,4,true)
				draw_line(Vector2(x*9,-13),Vector2(x*18,-17),GOLD,4,true)
				draw_circle(Vector2(x*14,-2),5,Color("c98148"))
			draw_circle(Vector2(0,4),14,Color("edac65"))
			for x in [-5,5]: draw_circle(Vector2(x,2),2,INK)
			draw_circle(Vector2(0,12),6,Color("ff4652"))
		"gift":
			box(Rect2(-17,-8,34,26),Color("ff526c"),4)
			box(Rect2(-20,-11,40,8),Color("ff7982"),3)
			draw_rect(Rect2(-3,-11,6,29),GOLD)
			for x in [-7,7]: draw_circle(Vector2(x,-15),6,GOLD,false,3,true)
		"gear":
			for i in 8:
				var d := Vector2.RIGHT.rotated(i*PI/4.)
				draw_line(d*9,d*15,WHITE,5,true)
			draw_circle(Vector2.ZERO,11,WHITE)
			draw_circle(Vector2.ZERO,5,INK)
		_:
			if id in Closet.ITEMS and Closet.ITEMS[id][0]!="top":
				garment(id)
			elif id in Closet.ITEMS:
				var dye := Color(Closet.paint(id))
				for x in [-1,1]: draw_line(Vector2(x*11,-11),Vector2(x*19,8),dye,10,true)
				box(Rect2(-13,-14,26,30),dye,5)
				draw_line(Vector2(0,-12),Vector2(0,15),INK,2)
				box(Rect2(-13,12,26,5),WHITE,2)
				box(Rect2(-12,-16,24,7),WHITE,3)
	draw_set_transform(Vector2.ZERO)

func slot(i: int,r: Rect2,edit: bool) -> void:
	var item: String = slots[i]
	var chosen := i==(selected if edit else active) or (edit and r.has_point(get_local_mouse_position()))
	box(r,Color("28547cee") if chosen else Color("102b47e8"),9,GOLD if chosen else Color("b3dbff44"))
	if i<10: txt(str(i+1),r.position.x+6,r.position.y+15,13,GOLD if chosen else ICE)
	if item!="":
		icon(item,r.get_center()+Vector2(0,3),r.size.x/68.)
		if equipped(item): draw_circle(r.end-Vector2(9,9),4,MINT)
		if item=="snow": txt("∞",r.end.x-19,r.end.y-5,15)
	if edit: boxes[i] = r
	elif item=="" and host.c.touch: hit(r,host.store)
	elif item!="": hit(r,use.bind(i))

func bar(y: float,edit: bool) -> void:
	var step := 74. if edit else (50. if host.c.touch else 60.)
	for i in 10: slot(i,Rect2(size.x/2+(i-5)*step+2,y,step-4,step-4),edit)

func _draw() -> void:
	hits.clear()
	boxes.clear()
	match host.screen:
		"play","chat": hud()
		"store": inventory()
		"map": atlas()
		"shop": shop()
		"pause": pause_panel()
		"modes": games_panel()
		"players": players_panel()
		"results": players_panel()

func hud() -> void:
	mini_chart()
	var x := size.x-358
	var data := view.state
	var id := multiplayer.get_unique_id()
	var hp := int(data.get("hp",0)) if view.online else 100
	var online := int(data.get("online",data.get("count",0))) if view.online else 0
	var name_tag: String = host.api.SERVERS[host.api.server_id].name if view.online else t("Без сети","Offline")
	box(Rect2(x,20,330,126),NIGHT,18)
	draw_texture_rect(star,Rect2(x+12,32,42,42),false)
	txt("WinterLand",x+63,48,20)
	txt(name_tag,x+64,69,15,GOLD)
	draw_circle(Vector2(x+210,43),4,MINT if view.online else ICE)
	txt(str(online)+" "+(t("в комнате","in room") if view.online and not data.has("online") else t("онлайн","online")),x+221,49,14)
	txt("ID  "+(str(id) if view.online else "—"),x+192,70,14,ICE)
	draw_line(Vector2(x+14,82),Vector2(x+316,82),Color("ffffff22"))
	draw_circle(Vector2(x+39,113),22,Color("962e49"))
	draw_arc(Vector2(x+39,113),21,-PI/2,-PI/2+TAU*hp/100.,48,Color("ff6278"),4,true)
	txt("♥",x+18,121,22,WHITE,42,true)
	txt(("—" if view.online and not data.has("hp") else str(hp))+" HP",x+72,111,17)
	box(Rect2(x+72,119,99,6),Color("352b40"),3)
	if hp>0: box(Rect2(x+72,119,.99*hp,6),Color("ff6177"),3)
	txt("❄ "+Closet.number(host.balance()),x+181,120,15,MINT)
	icon(host.gear().get("cast",slots[active] if active>=0 else "snow"),Vector2(x+298,113),.9)
	var banner := Rect2(x+70,157,260,52)
	box(banner,Color("126775f5"),13,Color("88f9e854"))
	icon("gift",Vector2(x+101,184),.84)
	txt(t("Зимний магазин","Winter shop"),x+133,190,18)
	txt("›",x+301,191,26,GOLD)
	hit(banner,shop_page)
	box(Rect2(x+6,157,52,52),NIGHT)
	icon("gear",Vector2(x+32,183))
	hit(Rect2(x+6,157,52,52),host.settings)
	hit(Rect2(x,20,330,126),host.action.bind("players"))
	var open: bool = host.screen=="chat"
	var h := 138 if open else clampi(host.chat.size()*28+2,30,98)
	logbox.scroll_active = true
	logbox.mouse_filter = MOUSE_FILTER_STOP if open else MOUSE_FILTER_IGNORE
	logbox.position = Vector2(32,23)
	logbox.size = Vector2(446,h)
	if logbox.visible: box(Rect2(18,14,474,h+17),Color(.023,.098,.19,.55*logbox.modulate.a))
	var y := 29+h if logbox.visible else 24
	if open:
		input.position = Vector2(24,y+4)
		input.size = Vector2(360,48)
		btn(Rect2(391,y+4,56,48),"➤",func() -> void: host.send(input.text),true)
		btn(Rect2(453,y+4,46,48),"×",host.resume)
	elif view.online and (logbox.visible or host.c.touch):
		hit(Rect2(18,14,474,maxi(h+17,80)),host.action.bind("chat"))
	if slots.size()==SIZE: bar(size.y-79,false)
	if view.phase=="city" and not host.c.touch:
		btn(Rect2(size.x-156,size.y-74,130,46),t("Игры","Games"),host.modes,false,17)

func shop_page() -> void:
	host.show_page("shop")
	host.ui.pane.hide()
	host.ui.shade.hide()

func garment(_id: String) -> void: pass
func inventory() -> void: pass
func shop() -> void: pass

func pause_panel() -> void: pass
func games_panel() -> void: pass
func players_panel() -> void: pass
func atlas() -> void: pass
func mini_chart() -> void: pass

func magnify(mode: int) -> void:
	var old := zoom
	zoom = clampf(zoom*(1.5 if mode==0 else .666667),1.,6.)
	if mode==2:
		zoom = 1.
		pan = Vector2.ZERO
	else: pan *= zoom/old

func pointer(e: InputEvent) -> bool:
	if not visible: return false
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		point = e.position
		if panning and point.distance_to(drag_origin)>6: dragged = true
		if panning and dragged: pan = (pan+e.relative).limit_length(size.y*zoom*.65)
		return panning or source>=0
	if not (e is InputEventMouseButton or e is InputEventScreenTouch): return false
	if e is InputEventMouseButton:
		if host.screen=="shop" and inspect_item=="" and e.button_index in [4,5] and e.pressed:
			product_page = maxi(0,product_page+(1 if e.button_index==5 else -1))
			return true
		if host.screen in ["players","results"] and e.button_index in [4,5] and e.pressed:
			page_index = maxi(0,page_index+(1 if e.button_index==5 else -1))
			return true
		if host.screen=="map" and e.button_index==2 and e.pressed:
			chart.reset()
			return true
		if host.screen=="map" and e.button_index in [4,5] and e.pressed:
			magnify(e.button_index-4)
			return true
		if e.button_index!=1 or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: return false
	point = e.position
	if e.pressed:
		for h in hits:
			if h.r.has_point(point):
				h.cb.call()
				return true
		if host.screen=="shop" and inspect_item!="":
			if not fitting.get_rect().has_point(point):
				inspect_item = ""
				fitting.hide()
				return true
			return false
		if host.screen=="map":
			panning = true
			drag_origin = point
			dragged = false
			return true
		for i: int in boxes:
			if boxes[i].has_point(point):
				if selected>=0 and selected!=i: swap(selected,i)
				elif slots[i]!="": source = i
				return true
	else:
		if panning and not dragged and not view.world.arena:
			var target := chart.to_world(point)
			if absf(target.x)<=250 and absf(target.y)<=250: chart.mark(target)
		panning = false
		if source>=0:
			for i: int in boxes:
				if boxes[i].has_point(point):
					if i==source: selected = i if selected!=i else -1
					else: swap(source,i)
					break
			source = -1
			return true
	return false
