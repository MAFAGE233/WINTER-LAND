extends ColorRect

const UI = preload("res://scripts/ui/interface.gd")
const INK := Color("102b4b")
const TEAL := Color("00768c")
const SOFT := Color("506e87")
var host: Node
var ui: UI
var card := Control.new()
var modal: Control
var email: LineEdit
var nick: LineEdit
var password: LineEdit
var repeat: LineEdit
var body_type := "man"
var signup := false
var category := 0

func t(ru: String,en: String) -> String:
	return en if ui.english else ru

func setup(client: Node) -> void:
	host = client
	ui = host.ui
	color = Color("03122d99")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(card)
	card.size = Vector2(1020,620)
	resized.connect(place)
	place()
	hide()

func place() -> void:
	card.scale = Vector2.ONE*minf(1.15,minf(size.x/1100,size.y/690))
	card.position = (size-card.size*card.scale).round()/2

func close() -> void:
	hide()
	modal = null
	for child in card.get_children():
		card.remove_child(child)
		child.queue_free()

func rect(parent: Control,n: Control,x: float,y: float,w: float,h: float) -> void:
	parent.add_child(n)
	n.position = Vector2(x,y)
	n.size = Vector2(w,h)

func text(s: String,x: int,y: int,px := 18,c := INK,strong := true) -> Label:
	var l := ui.label(card,s,px,c,strong)
	l.position = Vector2(x,y)
	return l

func button(s: String,x: int,y: int,w: int,h: int,cb: Callable,gold := false,parent := card) -> Button:
	var b := ui.button(parent,s,cb,gold,h)
	b.pressed.connect(host.sound.click.play.bind(0.0))
	b.position = Vector2(x,y)
	b.size = Vector2(w,h)
	return b

func link(s: String,x: int,y: int,w: int,px: int,cb: Callable,c := SOFT) -> Button:
	var b := button(s,x,y,w,42,cb)
	for state in ["normal","hover","pressed"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.add_theme_color_override("font_color",c)
	b.add_theme_color_override("font_hover_color",TEAL)
	b.add_theme_color_override("font_pressed_color",INK)
	b.add_theme_font_size_override("font_size",px)
	b.size = Vector2(w,42)
	return b

func block(parent: Control,x: int,y: int,w: int,h: int,c: Color) -> void:
	var box := ColorRect.new()
	box.color = c
	box.mouse_filter = MOUSE_FILTER_IGNORE
	rect(parent,box,x,y,w,h)

func welcome(keys: Array,captions: Array) -> Button:
	frame(false,true)
	text("W I N T E R L A N D",36,42,18,UI.GOLD)
	text(t("Снежногорск","Snowtown"),35,79,37,Color.WHITE)
	text(t("Вход в мир","Enter world"),36,143,20,UI.ICE)
	text(t("Управление","Controls"),476,30,30)
	var step := 420./keys.size()
	for i in keys.size():
		var y := 93.+i*step
		var field := Panel.new()
		var style := ui.panel(Color("dbeaf6"),11)
		style.shadow_size = 0
		field.add_theme_stylebox_override("panel",style)
		rect(card,field,476,y,141,42)
		var key := text(keys[i],477,roundi(y+9),16,INK)
		key.size.x = 139
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text(captions[i],638,roundi(y+9),17,INK)
	button(t("Отмена","Cancel"),36,517,358,58,host.home)
	return button(t("Подключаемся…","Connecting…"),476,517,490,58,host.resume,true)

func frame(dim := false,loading := false) -> void:
	close()
	ui.pane.hide()
	ui.shade.hide()
	show()
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel",ui.panel(Color("f3faff"),24))
	rect(card,panel,0,0,1020,620)
	var art := preload("res://scripts/ui/alpine.gd").new()
	rect(card,art,0,0,430,620)
	var mask := ui.panel(Color.WHITE,24)
	mask.corner_radius_top_right = 0
	mask.corner_radius_bottom_right = 0
	mask.shadow_size = 0
	var clip := Panel.new()
	clip.add_theme_stylebox_override("panel",mask)
	rect(card,clip,0,0,430,620)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	art.reparent(clip,false)
	if dim: block(clip,0,0,430,620,Color("071f42ac"))
	card.modulate.a = .25
	create_tween().tween_property(card,"modulate:a",1.,.18)
	if loading: return
	link("×",955,24,44,32,host.back)
	if not host.view.playing: server_button(card,36,512,358)

func server_button(parent: Control,x: int,y: int,w: int,id := "") -> void:
	var selected: bool = id==host.api.server_id
	var entry: String = id if id!="" else host.api.server_id
	var b := button(host.api.SERVERS[entry].name,x,y,w,68,choose.bind(entry) if id!="" else servers,selected,parent)
	for i in 3:
		block(b,27,22+8*i,36,8,[Color.WHITE,Color("0944ae"),Color("e32c3f")][i])
	var arrow := ui.label(b,"✓" if selected else "›",26,INK if selected else UI.GOLD,true)
	arrow.position = Vector2(w-45,14)

func choose(id: String) -> void:
	if host.api.pinned:
		host.api.select_server(id)
		host.api.load_account()
		host.api.config.save(host.api.config_path)
	dismiss()

func dismiss() -> void:
	modal.queue_free()
	modal = null

func servers() -> void:
	if modal: return
	if get_viewport().gui_get_focus_owner(): get_viewport().gui_get_focus_owner().release_focus()
	modal = ColorRect.new()
	modal.color = Color("051637cf")
	rect(card,modal,0,0,1020,620)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel",ui.panel(INK,22))
	rect(modal,panel,251,161,518,298)
	var l := ui.label(modal,t("Выбор сервера","Choose server"),28,Color.WHITE,true)
	l.position = Vector2(293,195)
	var y := 261
	for id: String in host.api.SERVERS:
		server_button(modal,293,y,434,id)
		y += 80
	button(t("Назад","Back"),293,y+24,434,52,dismiss,false,modal)

func field(title: String,hint: String,y: int,secret := false) -> LineEdit:
	text(title,490,y,16,SOFT)
	var f := LineEdit.new()
	f.secret = secret
	f.placeholder_text = hint
	f.max_length = 100
	f.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD if secret else LineEdit.KEYBOARD_TYPE_DEFAULT
	f.add_theme_font_size_override("font_size",21)
	f.add_theme_color_override("font_color",INK)
	f.add_theme_color_override("font_placeholder_color",Color("748da5"))
	f.add_theme_color_override("caret_color",TEAL)
	for state in ["normal","focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color.TRANSPARENT
		st.border_color = TEAL if state=="focus" else Color("c5d9e8")
		st.border_width_bottom = 2
		f.add_theme_stylebox_override(state,st)
	rect(card,f,490,y+23,464,43)
	return f

func login(create := false) -> void:
	var mail := email.text if is_instance_valid(email) and email.is_inside_tree() else ""
	frame()
	signup = create
	var star := TextureRect.new()
	star.texture = preload("res://assets/icons/star.svg")
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect(card,star,181,48,68,68)
	var title := text("WinterLand",0,119,43,Color.WHITE)
	title.size.x = 430
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := text("O  N  L  I  N  E",0,180,17,UI.GOLD)
	sub.size.x = 430
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text(t("ИГРОВОЙ СЕРВЕР","GAME SERVER"),40,480,15,UI.ICE)
	link(t("Вход","Login"),488,46,87,28,login.bind(false),SOFT if create else TEAL)
	text("/",591,50,25,Color("b1c9da"),false)
	link(t("Регистрация","Sign up"),620,46,201,28,login.bind(true),TEAL if create else SOFT)
	block(card,623 if create else 490,96,195 if create else 83,4,TEAL)
	if create:
		var dressing := preload("res://scripts/ui/fitting.gd").new()
		rect(card,dressing,87,18,256,355)
		dressing.model.dress({"body":body_type})
		var man := button(t("Мужской","Male"),33,392,174,53,Callable(),body_type=="man")
		var woman := button(t("Женский","Female"),220,392,174,53,Callable(),body_type=="woman")
		var choose_body := func(body: String) -> void:
			body_type = body
			dressing.model.dress({"body":body})
			for b: Button in [man,woman]:
				var chosen := (b==man)==(body=="man")
				for mode in ["normal","hover","pressed"]:
					b.add_theme_stylebox_override(mode,ui.panel(UI.GOLD if chosen else INK))
					b.add_theme_color_override("font_color" if mode=="normal" else "font_"+mode+"_color",INK if chosen else Color.WHITE)
		man.pressed.connect(choose_body.bind("man"))
		woman.pressed.connect(choose_body.bind("woman"))
		star.hide()
		title.hide()
		sub.hide()
		nick = field(t("Имя игрока","Player name"),t("Ваш никнейм","Nickname"),121)
		nick.max_length = 18
	email = field(t("Электронная почта","Email"),"player@example.com",203 if create else 155)
	email.text = mail
	email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	password = field(t("Пароль","Password"),t("От 8 символов","8 characters or more"),285 if create else 265,true)
	email.text_submitted.connect(func(_s: String) -> void: password.grab_focus())
	if create:
		repeat = field(t("Подтверждение пароля","Confirm password"),t("Повторите пароль","Repeat password"),367,true)
		repeat.text_submitted.connect(func(_s: String) -> void: submit())
		nick.text_submitted.connect(func(_s: String) -> void: email.grab_focus())
	password.text_submitted.connect(func(_s: String) -> void:
		if create: repeat.grab_focus()
		else: submit())
	var check := link("",488,446 if create else 385,466,18,func() -> void:
		host.auto_login = not host.auto_login
		update_check())
	check.name = "AutoLogin"
	check.alignment = HORIZONTAL_ALIGNMENT_LEFT
	update_check()
	button(t("Создать аккаунт","Create account") if create else t("Войти","Login"),490,512,236,60,submit,true)
	link(t("Войти как гость","Play as guest"),747,520,210,19,host.auth_guest,TEAL)

func update_check() -> void:
	var b: Button = card.get_node("AutoLogin")
	b.text = ("☑   " if host.auto_login else "☐   ")+t("Автовход на этом устройстве","Sign in automatically on this device")

func submit() -> void:
	if modal: return
	if signup and nick.text.strip_edges()=="":
		ui.say(t("Укажите имя игрока","Enter player name"))
	elif signup and repeat.text!=password.text:
		ui.say(t("Пароли не совпадают","Passwords do not match"))
	else:
		host.authenticate(email.text,password.text,nick.text.strip_edges() if signup else "",signup)

func settings(tab := 0) -> void:
	category = tab
	frame(true)
	var tabs := [t("Графика","Graphics"),t("Камера","Camera"),t("Звук","Audio"),t("Игра","Game")]
	text(t("Настройки","Settings"),40,49,35,Color.WHITE)
	for i in tabs.size():
		button(tabs[i],36,111+i*70 if host.c.touch else 139+i*78,358,56 if host.c.touch else 60,settings.bind(i),tab==i)
	if host.c.touch:
		button(t("Редактор кнопок","Edit controls"),36,402,358,64,host.pad.edit_layout)
	text(tabs[tab],485,49,33)
	button(t("Готово","Done"),485,513,470,60,host.back,true)
	match tab:
		0:
			var levels := ["Минимум","Низкое","Среднее","Высокое","Ультра"] if not ui.english else ["Lowest","Low","Medium","High","Ultra"]
			option(t("Качество","Quality"),levels[host.view.quality],139,func() -> void:
				host.view.quality = (host.view.quality+1)%5
				host.view.world.quality(host.view.quality)
				host.save("quality",host.view.quality))
			option(t("Лимит FPS","FPS limit"),str(Engine.max_fps) if Engine.max_fps else t("Без лимита","Unlimited"),224,func() -> void:
				var caps := [30,60,90,120,0]
				Engine.max_fps = caps[(caps.find(Engine.max_fps)+1)%5]
				host.save("fps",Engine.max_fps))
			option(t("Снегопад","Snowfall"),on_off(host.view.snowfall),309,func() -> void:
				host.view.snowfall = not host.view.snowfall
				host.view.world.snow.emitting = host.view.snowfall
				host.save("snow",host.view.snowfall))
			option(t("FPS и статистика","Performance stats"),on_off(host.debug),394,func() -> void:
				host.debug = not host.debug
				host.save("debug",host.debug))
		1:
			slider(t("Чувствительность","Sensitivity"),140,2,24,host.c.sensitivity*2000,func(v: float) -> void:
				host.c.sensitivity = v/2000
				host.save("sensitivity",host.c.sensitivity))
			slider(t("Угол обзора от третьего лица","Third person FOV"),255,55,90,host.view.fov,func(v: float) -> void:
				host.view.fov = v
				host.save("fov",v))
			option(t("Инверсия по вертикали","Invert Y axis"),on_off(host.c.invert_y),387,func() -> void:
				host.c.invert_y = not host.c.invert_y
				host.save("invert",host.c.invert_y))
		2:
			var titles := [t("Общая громкость","Master"),t("Музыка","Music"),t("Эффекты","Effects"),t("Интерфейс","Interface")]
			for i in titles.size():
				var index := 4 if i==3 else i
				var bus := AudioServer.get_bus_name(index)
				slider(titles[i],130+i*92,0,100,AudioServer.get_bus_volume_linear(index)*100,func(v: float) -> void:
					host.sound.volume(bus,v/100.)
					host.api.config.set_value("audio",bus,v/100.)
					host.api.config.save(host.api.config_path))
		3:
			option(t("Язык","Language"),t("Русский","English"),139,func() -> void:
				ui.english = not ui.english
				host.save("en",ui.english)
				host.setup_nav())
			option(t("Чат","Chat"),on_off(not host.muted),224,func() -> void:
				host.muted = not host.muted
				host.save("mute",host.muted))
			option(t("Автовход","Auto login"),on_off(host.auto_login),309,func() -> void:
				host.auto_login = not host.auto_login
				host.save("auto",host.auto_login)
				if not host.auto_login: host.api.forget()
				elif host.view.online: host.api.persist(t("Игрок","Player")))
			if host.api.saved!="": button(t("Сменить аккаунт","Switch account"),485,378,470,49,host.switch_account)
			if host.view.playing:
				var paid: bool = host.bonus_taken()
				var caption := t("Бонус уже получен","Bonus claimed") if paid else t("Получить 1 000 000 снежинок","Claim 1,000,000 flakes")
				button(caption,485,441,470,51,host.bonus,true).disabled = paid

func on_off(value: bool) -> String:
	return t("Вкл.","On") if value else t("Выкл.","Off")

func option(title: String,value: String,y: int,cb: Callable) -> void:
	text(title,485,y+13,19)
	button(value+"   ›",760,y,195,54,func() -> void:
		cb.call()
		settings(category))

func slider(title: String,y: int,low: float,high: float,value: float,cb: Callable) -> void:
	text(title,485,y)
	var number := text(str(roundi(value)),911,y,18,TEAL)
	var bar := HSlider.new()
	bar.min_value = low
	bar.max_value = high
	bar.value = value
	for state in ["slider","grabber_area","grabber_area_highlight"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("a3c4d9") if state=="slider" else TEAL
		style.set_corner_radius_all(4)
		style.content_margin_top = 8
		bar.add_theme_stylebox_override(state,style)
	rect(card,bar,485,y+26,470,42)
	bar.value_changed.connect(func(v: float) -> void:
		number.text = str(int(v))
		cb.call(v))
