extends "res://scripts/ui/overlay.gd"

const ART := [
	preload("res://assets/icons/event0.svg"),preload("res://assets/icons/event1.svg"),
	preload("res://assets/icons/event2.svg"),preload("res://assets/icons/event3.svg"),
	preload("res://assets/icons/event4.svg")
]
const PAPER := Color("f3faff")
const TEAL := Color("08778b")
const MUTED := Color("54728e")
var hover := {}
var pause_index := 0

func lift(id: int,r: Rect2) -> float:
	var goal := 1. if r.has_point(get_local_mouse_position()) else 0.
	hover[id] = lerpf(hover.get(id,0.),goal,clampf(get_process_delta_time()*14,0,1))
	return hover[id]*5.+(ease(clampf((entered-id*.035)/.34,0.,1.),-2.)-1.)*18.

func badge(x: float,y: float,caption: String,fg := WHITE,bg := Color("0d2348b0")) -> void:
	var w: float = host.ui.bold.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+26
	box(Rect2(x,y,w,30),bg,15)
	txt(caption,x+13,y+20,14,fg)

func tile(id: int,r: Rect2,title: String,tag: String,sub: String,cb: Callable,small := false) -> void:
	hit(r,cb)
	r.position.y -= lift(id,r)
	var x := r.position.x
	var y := r.position.y
	var pad := 19 if small else 28
	box(Rect2(r.position+Vector2(0,7),r.size),Color("081d423e"),21)
	draw_texture_rect(ART[id],r,false)
	if hover[id]>.03: box(r,Color(1,1,1,.065*hover[id]),21)
	badge(x+pad,y+pad,tag,GOLD)
	txt(title,x+pad,y+r.size.y*.61,22 if small else 29,WHITE)
	txt(sub,x+pad,r.end.y-24,15 if small else 17,WHITE)
	draw_circle(r.end-Vector2(32,32),19,INK)
	txt("›",r.end.x-51,r.end.y-23,27,GOLD,38,true)

func games_panel() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("061833ae"))
	var o := (size-Vector2(1140,638))/2
	box(Rect2(o,Vector2(1140,638)),PAPER,29)
	draw_texture_rect(star,Rect2(o+Vector2(35,29),Vector2(59,59)),false)
	txt(t("Мини-игры","Mini-games"),o.x+112,o.y+60,32,INK)
	txt("W I N T E R L A N D    /    O N L I N E",o.x+113,o.y+84,13,TEAL)
	btn(Rect2(o+Vector2(1045,28),Vector2(60,54)),"×",host.resume,false,25)
	var net: bool = view.online and view.phase=="city"
	var note := t("Только онлайн","Online only")
	tile(0,Rect2(o+Vector2(34,116),Vector2(498,231)),t("Снежная битва","Snowball fight"),t("2–16 ИГРОКОВ","2–16 PLAYERS"),t("Сражение команд","Team match") if net else note,start_mode.bind("battle"))
	tile(1,Rect2(o+Vector2(550,116),Vector2(556,231)),t("Спасти Новый год","Save New Year"),t("1 ПРОТИВ 4","1 VS 4"),t("Зажгите четыре маяка","Light four beacons") if net else note,start_mode.bind("rescue"))
	tile(2,Rect2(o+Vector2(34,363),Vector2(633,239)),t("Снежное ралли","Snow rally"),t("ЗАЕЗД НА ВРЕМЯ","TIME TRIAL"),record(1,t("Кабриолет  /  4 точки","Car  /  4 gates")),chart.race.bind(1))
	tile(3,Rect2(o+Vector2(685,363),Vector2(421,239)),t("По льду","Ice trail"),t("НА ОЛЕНЕ","REINDEER"),record(2,t("Каток  /  5 точек","Rink  /  5 gates")),chart.race.bind(2))

func record(kind: int,fallback: String) -> String:
	var time: float = host.api.config.get_value("game","record"+str(kind),0.)
	return t("Рекорд  %.1f с","Record  %.1f s")%time if time>0 else fallback

func start_mode(mode: String) -> void:
	if not view.online:
		host.ui.say(t("Для этого режима войдите в сетевую игру","Join online to play this mode"))
		return
	chart.reset()
	host.queue(mode)

func pause_buttons() -> Array:
	var result := [[t("Продолжить","Resume"),host.resume],[t("Карта","Map"),host.action.bind("map")],[t("Инвентарь","Inventory"),host.store],[t("Настройки","Settings"),host.settings]]
	if view.online:
		if view.phase!="city": result.append([t("В город","Leave match"),host.leave])
		else: result.append([t("Игроки","Players"),host.action.bind("players")])
		if host.api.saved!="": result.append([t("Перезайти","Reconnect"),rejoin])
	result.append([t("В главное меню","Main menu"),host.home])
	result.append([t("Выйти из игры","Quit"),host.get_tree().quit])
	return result

func rejoin() -> void:
	host.home()
	host.play_online()

func pause_key(keycode: int) -> bool:
	var items := pause_buttons()
	match keycode:
		KEY_UP: pause_index = posmod(pause_index-1,items.size())
		KEY_DOWN: pause_index = (pause_index+1)%items.size()
		KEY_ENTER,KEY_KP_ENTER: items[pause_index][1].call()
		_: return false
	return true

func pause_panel() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("07142333"))
	for i in 145:
		var col := Color("06162f")
		col.a = 1.-smoothstep(.33,1.,i/145.)
		draw_rect(Rect2(i*5,0,5,size.y),col)
	var x := 68.-22.*pow(1.-minf(1.,entered*4.),3)
	var y := size.y*.5-302.
	draw_texture_rect(star,Rect2(x,y,62,62),false)
	txt("WinterLand",x+76,y+33,34)
	txt("O  N  L  I  N  E",x+78,y+58,16,GOLD)
	txt(t("М Е Н Ю   П А У З Ы","P A U S E"),x+4,y+115,14,ICE)
	draw_line(Vector2(x+160,y+110),Vector2(x+315,y+110),Color("ffffff55"))
	var items := pause_buttons()
	for i in items.size():
		var r := Rect2(x,y+144+i*55,315,49)
		var focus := i==pause_index or r.has_point(get_local_mouse_position())
		if focus: box(r,GOLD if i==pause_index else Color("28527a"),14)
		txt(items[i][0],x+27,r.position.y+32,20,INK if i==pause_index else WHITE)
		if focus: txt("›",x+279,r.position.y+33,25,INK if i==pause_index else WHITE)
		hit(r,items[i][1])
	var right := size.x-394
	var server: String = host.api.SERVERS[host.api.server_id].name if view.online else t("Без сети","Offline")
	box(Rect2(right,y+4,354,65),NIGHT,18)
	draw_texture_rect(star,Rect2(right+12,y+15,42,42),false)
	txt(server,right+67,y+44,20)
	txt("❄ "+Closet.number(host.balance()),right+213,y+43,16,MINT)
	tile(4,Rect2(right,y+106,354,175),t("Зимний магазин","Winter shop"),t("КОЛЛЕКЦИЯ","COLLECTION"),t("Открыть витрину","Browse"),shop_page,true)
	if view.phase=="city":
		tile(0,Rect2(right,y+302,354,175),t("Мини-игры","Mini-games"),t("СЕЗОН  01","SEASON  01"),t("Выбрать режим","Choose mode"),host.modes,true)
	box(Rect2(0,size.y-52,size.x,52),NIGHT,0)
	txt("WINTERLAND   /   ONLINE",40,size.y-19,15,ICE)
	txt("%02d:%02d" % [int(entered)/60,int(entered)%60],size.x/2-25,size.y-19,17,GOLD)
	if not host.c.touch: txt(t("↑ ↓   Выбор      Enter   Открыть      Esc   Назад","↑ ↓   Select      Enter   Open      Esc   Back"),size.x-426,size.y-19,16)

func players_panel() -> void:
	var results: bool = host.screen=="results"
	var mine := multiplayer.get_unique_id()
	var rows: Dictionary = host.wire.directory.duplicate() if view.online and not results else {}
	if rows.is_empty() and view.online:
		for id: int in host.wire.roster:
			var p: Array = host.wire.roster[id]
			rows[id] = [p[0],p[1],-1,view.state.get("mode","city")]
	if not view.online: rows[mine] = [t("Вы","You"),coat(),0,"city"]
	if rows.has(mine) and view.online: rows[mine][2] = int(host.api.profile.get("flakes",0))
	var ids := rows.keys()
	var scores: Dictionary = view.state.get("players",{})
	if results:
		ids = scores.keys()
		ids.sort_custom(func(a: int,b: int) -> bool: return scores[a][7]>scores[b][7])
	else:
		ids.sort()
		if ids.has(mine):
			ids.erase(mine)
			ids.push_front(mine)
	var count := ids.size()
	var pages := maxi(1,ceili(count/8.))
	page_index = clampi(page_index,0,pages-1)
	var w := minf(1470,size.x-116)
	var x := (size.x-w)/2
	var y := (size.y-644)/2
	draw_rect(Rect2(Vector2.ZERO,size),Color("041124a8"))
	box(Rect2(x,y,w,644),PAPER,30)
	box(Rect2(x,y,w,102),INK,28)
	draw_rect(Rect2(x,y+60,w,42),INK)
	draw_texture_rect(star,Rect2(x+26,y+19,62,62),false)
	txt("WinterLand",x+103,y+50,29)
	var subtitle: String = host.api.SERVERS[host.api.server_id].name if view.online else t("Без сети","Offline")
	if results:
		var totals: Array = view.state.scores
		subtitle = t("Итоги матча","Match results")+"   ·   "+(("%d : %d" % totals) if view.state.mode=="battle" else (t("Праздник спасён","Holiday saved") if totals[0]==1 else t("Победил Морок","Wraith won")))
	txt(subtitle,x+104,y+76,17,GOLD)
	draw_circle(Vector2(x+w-292,y+51),6,MINT)
	txt((t("Игроков  ","Players  ") if results or not view.online else t("Онлайн  ","Online  "))+str(view.state.get("online",count) if not results and view.online else count),x+w-273,y+58,20)
	btn(Rect2(x+w-82,y+24,54,52),"×",host.leave if results else host.resume,false,24)
	var col := [x+55,x+w*.44,x+w*.66,x+w*.84]
	var labels := [t("ИГРОК","PLAYER"),"ID",t("РЕЖИМ","MODE"),t("ОЧКИ","SCORE") if results else t("СНЕЖИНКИ","FLAKES")]
	for i in 4: txt(labels[i],col[i],y+139,15,MUTED)
	for i in 8:
		var k := page_index*8+i
		if k>=count: break
		var pid: int = ids[k]
		var row: Array = rows.get(pid,["…","orange",-1,"city"])
		var top := y+156+i*51
		box(Rect2(x+28,top,w-56,47),Color("cbeeed") if pid==mine else (Color("e6f0fa") if i%2 else WHITE),12)
		var colour := Color(View.COLORS.get(row[1],"97b2cd"))
		draw_circle(Vector2(col[0]+12,top+23),16,colour)
		txt(str(row[0]).left(1).to_upper(),col[0]-4,top+29,16,WHITE,32,true)
		txt(row[0],col[0]+46,top+30,18,INK)
		txt(str(pid) if view.online else "—",col[1],top+30,17,MUTED)
		var mode: String = {"city":t("Город","Town"),"battle":t("Битва","Battle"),"rescue":t("Спасение","Rescue")}.get(row[3],"—")
		txt(mode,col[2],top+30,17,INK)
		txt(str(scores[pid][7]) if results else (str(row[2]) if row[2]>=0 else "—"),col[3],top+30,18,TEAL)
	if results: btn(Rect2(x+34,y+579,216,49),t("В город","Return"),host.leave,true)
	else: txt(t("Список игроков","Player list")+"   /   "+str(count),x+49,y+608,16,MUTED)
	if page_index>0: btn(Rect2(x+w-240,y+577,58,50),"‹",func() -> void: page_index -= 1)
	txt("%d / %d" % [page_index+1,pages],x+w-180,y+609,17,INK,90,true)
	if page_index+1<pages: btn(Rect2(x+w-89,y+577,58,50),"›",func() -> void: page_index += 1)

func mini_chart() -> void:
	var r := Rect2(mask.position,mask.size)
	box(r.grow(2),Color.TRANSPARENT,22,Color("193a59df"))
	hit(r,host.action.bind("map"))
	var label := t("Карта","Map") if host.c.touch else t("Карта   M","Map   M")
	badge(r.position.x+9,r.end.y-39,label,WHITE,NIGHT)
	if chart.destination!=Vector2.INF:
		var distance := roundi(chart.player().distance_to(chart.destination))
		var direction := chart.player().direction_to(chart.destination).rotated(host.c.yaw)
		var p := Vector2(size.x/2,104)
		box(Rect2(p-Vector2(77,23),Vector2(154,46)),NIGHT,22)
		txt(str(distance)+t(" м"," m"),p.x-17,p.y+7,18,GOLD)
		draw_set_transform(p-Vector2(43,0),direction.angle()+PI/2)
		draw_colored_polygon(PackedVector2Array([Vector2(0,-14),Vector2(11,10),Vector2(0,6),Vector2(-11,10)]),GOLD)
		draw_set_transform(Vector2.ZERO)
		if not chart.checkpoints.is_empty():
			badge(p.x-92,p.y+33,("%d / %d    ·    %.1f s" % [chart.stage+1,chart.checkpoints.size(),chart.race_time]),GOLD,NIGHT)

func atlas() -> void:
	var arena := view.world.arena
	var x := 26.
	var y := 30.
	box(Rect2(x,y,300,169 if arena else 326),NIGHT,25)
	txt(t("КАРТА МИРА","WORLD MAP"),x+22,y+35,14,GOLD)
	txt(t("Арена","Arena") if arena else t("Снежногорск","Snowtown"),x+22,y+76,27)
	txt(t("Игроков на карте","Players on map")+"   "+str(chart.others.size()+1),x+23,y+114,16,MINT)
	if not arena:
		txt(t("Нажмите, чтобы поставить","Tap to place a marker"),x+23,y+157,16,ICE)
		txt(t("метку на карте",""),x+23,y+179,16,ICE)
		btn(Rect2(x+20,y+205,258,45),t("Площадь","Plaza"),chart.mark.bind(Vector2(0,10)))
		btn(Rect2(x+20,y+261,258,45),t("Каток","Rink"),chart.mark.bind(Layout.LAKE))
	if chart.destination!=Vector2.INF:
		btn(Rect2(x,y+342,300,53),t("Снять метку","Clear waypoint") if chart.checkpoints.is_empty() else t("Завершить заезд","End trial"),chart.reset,true)
	btn(Rect2(size.x-86,24,60,54),"×",host.resume,false,26)
	for i in 3: btn(Rect2(size.x-86,size.y-232+i*64,58,56),["+","−","◎"][i],magnify.bind(i),false,24)
	box(Rect2(24,size.y-88,286,60),NIGHT)
	draw_circle(Vector2(51,size.y-58),8,Color("578eff"))
	txt(t("Вы","You")+"    %d, %d" % [view.body.p.x,view.body.p.z],72,size.y-51,18)
	txt("×%.1f" % zoom,231,size.y-51,16,ICE)
