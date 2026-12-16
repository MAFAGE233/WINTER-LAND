extends "res://scripts/ui/dashboard.gd"

func garment(id: String) -> void:
	var color := Color(Closet.paint(id))
	match Closet.ITEMS[id][0]:
		"pants":
			for i in [-1,1]:
				draw_line(Vector2(i*6,-12),Vector2(i*9,17),color,13,true)
				if id=="cargo": box(Rect2(i*9-6,-3,12,10),color.darkened(.24),2)
				if id=="jog" or id=="ice": draw_line(Vector2(i*11,-11),Vector2(i*14,16),ICE,2)
			box(Rect2(-13,-17,26,10),color,2)
			box(Rect2(-13,-18,26,4),INK,1)
			draw_rect(Rect2(-3,-18,6,4),GOLD)
		"boots":
			box(Rect2(-16,-13,17,26),color,4)
			box(Rect2(-15,0,34,14),color,5)
			box(Rect2(-16,10,35,5),Color("869db2"),2)
			for i in 3: draw_line(Vector2(-6,i*5-8),Vector2(3,i*5-8),INK,2)
		"hat":
			if id=="crown":
				draw_colored_polygon(PackedVector2Array([Vector2(-19,-11),Vector2(-9,-2),Vector2(0,-18),Vector2(10,-2),Vector2(19,-11),Vector2(14,12),Vector2(-14,12)]),color)
				draw_circle(Vector2(0,3),4,Color("d93151"))
			else:
				draw_circle(Vector2(0,1),16,color)
				box(Rect2(-19,6,38,10),WHITE if id=="santa" else color.lightened(.18),4)
				if id=="cap": box(Rect2(3,8,21,6),ICE,3)
				else: draw_circle(Vector2(0,-15),6,WHITE)
		"extra":
			match id:
				"scarf":
					box(Rect2(-15,-4,12,24),color,3)
					box(Rect2(-19,-12,38,14),color.lightened(.1),6)
					draw_rect(Rect2(-15,13,12,3),WHITE)
				"pack":
					box(Rect2(-15,-18,30,36),color,7)
					box(Rect2(-13,0,26,15),color.darkened(.3),3)
					box(Rect2(-4,-2,8,7),GOLD,1)
				"phones":
					draw_arc(Vector2.ZERO,16,PI,TAU,24,color,5,true)
					for i in [-1,1]: box(Rect2(i*15-5,-3,10,19),color,4)
				"shades":
					draw_line(Vector2(-20,-3),Vector2(20,-3),ICE,3)
					for i in [-1,1]: box(Rect2(i*10-9,-5,18,14),color,6,Color("7896ae"))
		"cast":
			draw_circle(Vector2.ZERO,19,Color(color,.26))
			draw_circle(Vector2.ZERO,15,color)
			draw_circle(Vector2.ZERO,9,WHITE)
			for i in 6:
				var v := Vector2.RIGHT.rotated(i*TAU/6)
				draw_line(v*5,v*21,color,2,true)
				draw_circle(v*21,2.6,WHITE)

func show_model(area: Rect2,id: String) -> void:
	fitting.position = area.position
	fitting.size = area.size
	fitting.show()
	fitting.model.dress(Closet.try_on(host.gear(),id))
	

func inventory() -> void:
	var o := (size-Vector2(1160,658))/2
	draw_rect(Rect2(Vector2.ZERO,size),Color("031024ce"))
	box(Rect2(o,Vector2(1160,658)),Color("0c233eef"),24,Color("8ab9d939"))
	txt(t("Инвентарь","Inventory"),o.x+32,o.y+53,32)
	txt("❄  "+Closet.number(host.balance()),o.x+891,o.y+51,19,GOLD)
	btn(Rect2(o+Vector2(1085,17),Vector2(50,48)),"×",host.resume,false,25)
	var id: String = slots[selected] if selected>=0 else ""
	var area := Rect2(o+Vector2(27,78),Vector2(343,404))
	box(area,Color("254869"),20)
	draw_circle(area.get_center(),152,Color("315679"))
	show_model(Rect2(o+Vector2(41,81),Vector2(261,392)),id)
	for i in Closet.PARTS.size():
		var part: String = Closet.PARTS[i]
		var worn: String = host.gear().get(part,"")
		var slot_rect := Rect2(o+Vector2(298,93+63*i),Vector2(56,56))
		box(slot_rect,Color("102e4c"),12,Color("84ccea4d"))
		if worn!="":
			icon(worn,slot_rect.get_center())
			hit(slot_rect,host.wear.bind(worn,true))
		else: txt("·",slot_rect.position.x,slot_rect.position.y+36,22,MUTED,56,true)
	txt(t("РЮКЗАК","BACKPACK"),o.x+395,o.y+100,15,ICE)
	txt("%d / 20" % (20-slots.slice(10).count("")),o.x+780,o.y+100,15,ICE)
	for i in 20:
		slot(i+10,Rect2(o+Vector2(395+(i%5)*90,117+(i/5)*91),Vector2(84,84)),true)
	var x := o.x+864
	box(Rect2(x,o.y+79,268,400),PAPER,20)
	txt(t("ПРИМЕРКА","FITTING"),x+21,o.y+118,14,TEAL)
	if id!="":
		draw_circle(Vector2(x+134,o.y+217),75,INK)
		icon(id,Vector2(x+134,o.y+217),2.6)
		txt(item_name(id),x,o.y+339,20,INK,268,true)
		var action := t("Снять","Remove") if equipped(id) else t("Надеть","Equip")
		if id=="snow": action = t("Бросить","Throw")
		elif id in ["car","deer"]: action = t("Транспорт","Ride")
		btn(Rect2(x+16,o.y+398,236,56),action,use.bind(selected),true)
	else:
		var hints := ["Выберите вещь,","чтобы примерить её.","","Поверните модель","мышью или пальцем.","","Снять вещь можно","нажатием на значок","рядом с героем."] if not host.ui.english else ["Select an item","to preview it.","","Drag the model","to rotate it.","","Use the icons next","to the character","to remove items."]
		for i in hints.size(): txt(hints[i],x+21,o.y+160+i*23,16,INK)
		btn(Rect2(x+16,o.y+399,236,54),t("Повернуть","Rotate"),func() -> void: fitting.angle += PI*.5,true)
	txt(t("БЫСТРЫЙ ДОСТУП","QUICK SLOTS"),o.x+212,o.y+531,15,ICE)
	txt(t("Клавиши 1–9 и 0","Keys 1–9 and 0"),o.x+793,o.y+531,15,ICE)
	bar(o.y+550,true)
	if not view.body.ride and view.phase=="city":
		btn(Rect2(o+Vector2(27,553),Vector2(158,58)),t("Курить","Smoke"),host.emote,false,16)
	btn(Rect2(o+Vector2(969,553),Vector2(161,58)),t("Магазин","Shop"),shop_page,false,16)
	if source>=0: icon(slots[source],point,1.35)

func filter_shop(index: int) -> void:
	department = index
	product_page = 0

func open_item(id: String) -> void:
	inspect_item = id
	fitting.angle = PI-.28 if id=="pack" else -.24
	hits.clear()

func close_item() -> void:
	inspect_item = ""
	fitting.hide()
	hits.clear()

func purchase() -> void:
	if inspect_item=="" or host.busy: return
	var id := inspect_item
	await host.wear(id,equipped(id))
	if inspect_item==id and id in owned(): close_item()

func shop() -> void:
	var o := (size-Vector2(1190,666))/2
	var x := o.x
	var y := o.y
	draw_rect(Rect2(Vector2.ZERO,size),Color("061326df"))
	box(Rect2(o,Vector2(266,666)),Color("0c203af2"),24,Color("92d4ff28"))
	txt(t("Магазин","Shop"),x+25,y+59,32)
	txt(t("БАЛАНС","BALANCE"),x+27,y+111,14,ICE)
	txt(Closet.number(host.balance())+"  ❄",x+25,y+151,27,GOLD)
	draw_line(o+Vector2(26,179),o+Vector2(238,179),Color("99ceff44"))
	var cats := ["Все товары","Верхняя одежда","Брюки","Обувь","Головные уборы","Аксессуары","Снегострелы"] if not host.ui.english else ["All items","Tops","Trousers","Footwear","Hats","Accessories","Snow casters"]
	for i in cats.size():
		var r := Rect2(o+Vector2(15,201+i*55),Vector2(236,49))
		if i==department: box(r,GOLD,11)
		elif r.has_point(get_local_mouse_position()): box(r,Color("294f70"),11)
		txt(cats[i],r.position.x+14,r.position.y+31,17,INK if i==department else WHITE)
		hit(r,filter_shop.bind(i))
	btn(Rect2(o+Vector2(14,598),Vector2(238,50)),t("Инвентарь","Inventory"),host.store,false,17)
	var ids := []
	for id: String in Closet.ITEMS:
		if department==0 or Closet.ITEMS[id][0]==Closet.PARTS[department-1]: ids.append(id)
	var count := ceili(ids.size()/12.)
	product_page = clampi(product_page,0,count-1)
	txt(cats[department],x+300,y+48,25)
	txt("%02d" % ids.size(),x+575,y+48,18,ICE)
	btn(Rect2(o+Vector2(1132,12),Vector2(54,48)),"×",host.resume,false,25)
	for i in 12:
		var j := product_page*12+i
		if j>=ids.size(): break
		var id: String = ids[j]
		var r := Rect2(o+Vector2(300+(i%4)*224,80+(i/4)*176),Vector2(212,164))
		var p := r.position
		var tint := Color(Closet.paint(id))
		box(r,Color("142b46").lerp(tint,.13),16,GOLD if inspect_item=="" and r.has_point(get_local_mouse_position()) else Color("ffffff24"))
		draw_circle(p+Vector2(106,53),41,Color(tint,.13))
		icon(id,p+Vector2(106,54),1.69)
		txt(item_name(id),p.x+15,p.y+120,17)
		var caption := Closet.number(Closet.ITEMS[id][1])+"  ❄"
		if id in owned(): caption = t("Надето","Equipped") if equipped(id) else t("В наличии","Owned")
		txt(caption,p.x+15,p.y+147,16,MINT if id in owned() else GOLD)
		hit(r,open_item.bind(id))
	if product_page>0: btn(Rect2(x+607,y+613,56,46),"‹",func() -> void: product_page -= 1)
	txt("%d / %d" % [product_page+1,count],x+679,y+643,17,ICE,120,true)
	if product_page+1<count: btn(Rect2(x+810,y+613,56,46),"›",func() -> void: product_page += 1)
	if inspect_item=="": return
	hits.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color("041224cc"))
	var p := size/2-Vector2(365,244)
	box(Rect2(p,Vector2(730,488)),PAPER,23)
	box(Rect2(p+Vector2(14,14),Vector2(315,460)),Color("24415d"),17)
	show_model(Rect2(p+Vector2(23,25),Vector2(298,434)),inspect_item)
	txt(t("ПРИМЕРКА","PREVIEW"),p.x+362,p.y+64,15,TEAL)
	btn(Rect2(p+Vector2(660,25),Vector2(48,46)),"×",close_item)
	txt(item_name(inspect_item),p.x+361,p.y+143,26,INK)
	var item: Array = Closet.ITEMS[inspect_item]
	txt(cats[Closet.PARTS.find(item[0])+1],p.x+361,p.y+187,18,MUTED)
	if item[0]=="cast":
		txt(t("F   /   Цветные снежки","F   /   Coloured snowballs"),p.x+361,p.y+228,16,TEAL)
		txt(t("Урон остаётся прежним.","Damage stays the same."),p.x+361,p.y+251,16,TEAL)
	var has := inspect_item in owned()
	txt(t("В вашем инвентаре","In inventory") if has else Closet.number(item[1])+"  ❄",p.x+361,p.y+316,23,INK)
	var action := t("Купить и надеть","Buy and equip")
	if has: action = t("Снять","Remove") if equipped(inspect_item) else t("Надеть","Equip")
	btn(Rect2(p+Vector2(360,381),Vector2(334,62)),action,purchase,true)

var finder := LineEdit.new()
var group := 0
var list_page := 0
var location_name := ""
var location_target := Vector2.ZERO
var legend := true

func setup(client: Node) -> void:
	super.setup(client)
	add_child(finder)
	finder.hide()
	finder.max_length = 36
	finder.clear_button_enabled = true
	finder.add_theme_font_size_override("font_size",17)
	finder.add_theme_stylebox_override("normal",host.ui.panel(Color("243751ec")))
	finder.text_changed.connect(func(_value: String) -> void:
		list_page = 0
		location_name = "")

func change() -> void:
	super.change()
	finder.hide()
	finder.release_focus()
	if host.screen=="map":
		finder.clear()
		group = 0
		list_page = 0
		location_name = ""
		legend = true

func hud() -> void:
	if view.online and not view.state.is_empty():
		for pid: int in view.state.players:
			tag(pid,view.state.players[pid])
	super.hud()

func tag(pid: int,a: Array) -> void:
	var own := pid==multiplayer.get_unique_id()
	if own and view.first: return
	var person: Node3D = view.hero if own else view.avatars.get(pid)
	if not is_instance_valid(person): return
	var height: float = (3.3 if a[5]==2 and view.world.rescue else 2.19)+[0.,.42,.97][a[10]]
	if a[2]&4: height -= .45
	var p := person.global_position+Vector3.UP*height
	if view.camera.is_position_behind(p) or p.distance_to(view.camera.global_position)>24: return
	var pos := view.camera.unproject_position(p)
	var row: Array = host.wire.roster.get(pid,[])
	var health := int(view.state.get("hp",100)) if own else (int(row[5]) if row.size()>5 else -1)
	var nick: String = a[4]
	var nick_width: float = host.ui.bold.get_string_size(nick,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+20
	var id_width: float = host.ui.bold.get_string_size(str(pid),HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+16
	var w := nick_width+id_width
	var x := roundf(pos.x-w*.5)
	var y := roundf(pos.y-51.)
	if y<2 or x+w<0 or x>size.x: return
	box(Rect2(x,y,w,29),NIGHT,9)
	txt(nick,x+10,y+20,16)
	box(Rect2(x+nick_width,y+2,id_width-2,25),GOLD,7)
	txt(str(pid),x+nick_width+6,y+19,12,INK)
	var left := roundf(pos.x-64)
	box(Rect2(left,y+32,128,16),Color("281827ef"),5)
	if health>0: box(Rect2(left+1,y+33,126.*health/100.,14),Color("df495d"),4)
	txt(str(health)+" HP" if health>=0 else "—",left,y+44,12,WHITE,128,true)
	if a[9]=="": return
	var message: String = a[9]
	var lines: Array[String] = []
	var line := ""
	for ch in message:
		if host.ui.bold.get_string_size(line+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>274:
			lines.append(line)
			line = ""
		line += ch
	lines.append(line)
	var width := 0.
	for value in lines: width = maxf(width,host.ui.bold.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
	var top := maxf(2,y-31-lines.size()*21)
	box(Rect2(pos.x-width*.5-13,top,width+26,15+lines.size()*21),WHITE,12)
	draw_colored_polygon(PackedVector2Array([Vector2(pos.x-9,y-17),Vector2(pos.x+9,y-17),Vector2(pos.x,y-8)]),WHITE)
	for i in lines.size(): txt(lines[i],pos.x-width*.5,top+22+i*21,16,INK)

func pointer(e: InputEvent) -> bool:
	if not visible: return false
	if host.screen=="map" and legend:
		if e is InputEventMouseButton or e is InputEventScreenTouch:
			if finder.get_rect().has_point(e.position): return false
			if e.position.x<337 and e.pressed:
				if e is InputEventMouseButton and e.button_index in [4,5]:
					list_page = maxi(0,list_page+(1 if e.button_index==5 else -1))
					return true
				for h in hits:
					if h.r.has_point(e.position):
						h.cb.call()
						return true
				return true
	if host.screen=="shop" and inspect_item!="" and (e is InputEventMouseButton or e is InputEventScreenTouch):
		if fitting.get_rect().has_point(e.position): return false
	return super.pointer(e)

func map_key(code: int) -> bool:
	if finder.has_focus(): return false
	match code:
		KEY_L: legend = not legend
		KEY_PAGEUP: magnify(0)
		KEY_PAGEDOWN: magnify(1)
		KEY_HOME: locate()
		_: return false
	return true

func locate() -> void:
	zoom = 1. if view.world.arena else 2.7
	var k := minf(size.y-60,size.x-320)/(Layout.ARENA_SPAN if view.world.arena else Layout.WORLD_SPAN)
	pan = -chart.player()*k*zoom

func places() -> Array:
	var result := []
	var names := ["Сосновый","Заречье","Северный","Сугробы","Западный","Восточный","Южный","Полярный"] if not host.ui.english else ["Pines","Riverside","North","Snowdrift","West","East","South","Polar"]
	if group!=2 or finder.text!="":
		result = [[t("Площадь","Plaza"),Vector2(0,8),1],[t("Северный каток","Ice rink"),Layout.LAKE,1],[t("Кабриолет","Convertible"),Layout.STANDS[0],1],[t("Северный олень","Reindeer"),Layout.STANDS[1],1]]
		for i in Layout.CENTRES.size(): result.append([names[i],Layout.CENTRES[i]+Vector2(3,3),0])
	for id: int in chart.others:
		result.append([host.wire.roster.get(id,[str(id)])[0],chart.others[id],2])
	var here := chart.player()
	result = result.filter(func(a: Array) -> bool:
		if finder.text!="": return str(a[0]).to_lower().contains(finder.text.to_lower())
		return group==0 or group==a[2])
	result.sort_custom(func(a: Array,b: Array) -> bool: return here.distance_squared_to(a[1])<here.distance_squared_to(b[1]))
	return result

func select_place(entry: Array) -> void:
	location_name = entry[0]
	location_target = entry[1]
	var k := minf(size.y-60,size.x-320)/Layout.WORLD_SPAN
	pan = -location_target*k*zoom

func atlas() -> void:
	if view.world.arena:
		finder.hide()
		super.atlas()
		return
	finder.visible = legend
	if legend:
		for i in 90:
			draw_rect(Rect2(i*5,0,5,size.y),Color(.018,.056,.117,.96*(1.-smoothstep(.66,1.,i/90.))))
		txt(t("Карта","Map"),29,65,33)
		txt("WINTERLAND   /   ONLINE",31,92,14,GOLD)
		finder.placeholder_text = t("Поиск мест и игроков","Find places and players")
		finder.position = Vector2(26,113)
		finder.size = Vector2(281,46)
		var groups := [t("Ближайшие места","Nearby"),t("Важные места","Landmarks"),t("Игроки","Players")+"   ·   "+str(chart.others.size())]
		for i in 3:
			var r := Rect2(26,178+i*52,281,44)
			box(r,[Color("188575"),Color("665198"),Color("276aa9")][i] if group==i else Color("ffffff19"),10)
			txt(groups[i],43,r.position.y+28,16)
			txt("›",278,r.position.y+29,20,GOLD)
			hit(r,filter_places.bind(i))
		var list := places()
		var count := maxi(1,int((size.y-450.)/47.))
		var pages := maxi(1,ceili(float(list.size())/count))
		list_page = clampi(list_page,0,pages-1)
		if list.is_empty(): txt(t("Ничего не найдено","No matches"),40,379,17,ICE)
		for j in count:
			var index := list_page*count+j
			if index>=list.size(): break
			var entry: Array = list[index]
			var r := Rect2(26,345+j*47,281,43)
			if r.has_point(get_local_mouse_position()) or location_name==entry[0]: box(r,Color("ffffff25"),9)
			draw_circle(Vector2(41,r.position.y+22),5,[GOLD,ICE,MINT][entry[2]])
			txt(str(entry[0]).left(17),55,r.position.y+28,16,WHITE,176)
			txt(str(roundi(chart.player().distance_to(entry[1])))+t(" м"," m"),241,r.position.y+27,15,ICE)
			hit(r,select_place.bind(entry))
		if list_page>0: btn(Rect2(27,size.y-98,54,43),"‹",func() -> void: list_page -= 1)
		if list_page+1<pages: btn(Rect2(248,size.y-98,54,43),"›",func() -> void: list_page += 1)
		txt("%d / %d" % [list_page+1,pages],134,size.y-70,16,ICE)
	var x := size.x-86
	btn(Rect2(x,26,58,50),"×",host.resume,false,25)
	for i in 3: btn(Rect2(x,size.y-274+i*56,54,48),["+","−","◎"][i],magnify.bind(i),false,24)
	btn(Rect2(size.x-176,size.y-104,144,48),t("Где я?","Find me"),locate)
	if chart.destination!=Vector2.INF:
		btn(Rect2(size.x-237,97,208,46),t("Убрать метку","Clear marker"),chart.reset,true)
	if location_name!="":
		var pos := size/2+Vector2(-78,53)
		box(Rect2(pos,Vector2(314,147)),NIGHT,18)
		txt(location_name,pos.x+18,pos.y+34,19,WHITE,239)
		txt("%d м" % roundi(chart.player().distance_to(location_target)),pos.x+19,pos.y+67,17,ICE)
		btn(Rect2(pos+Vector2(254,9),Vector2(46,42)),"×",func() -> void: location_name = "")
		btn(Rect2(pos+Vector2(15,86),Vector2(284,46)),t("Поставить метку","Set waypoint"),func() -> void:
			chart.mark(location_target)
			location_name = "",true)
	box(Rect2(0,size.y-43,size.x,43),NIGHT,0)
	txt(t("Снежногорск","Snowtown"),29,size.y-15,16,ICE)
	btn(Rect2(343,size.y-42,194,41),t("Легенда","Legend")+("" if host.c.touch else "   L"),func() -> void: legend = not legend,false,15)
	txt(t("Нажмите на карту, чтобы поставить метку","Tap the map to set a waypoint"),566,size.y-15,15,ICE)
	txt("×%.1f" % zoom,size.x-98,size.y-15,16,GOLD)

func filter_places(index: int) -> void:
	finder.clear()
	finder.release_focus()
	list_page = 0
	location_name = ""
	group = index
