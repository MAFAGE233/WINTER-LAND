extends Node
const UI = preload("res://scripts/ui/interface.gd")
const View = preload("res://scripts/gameplay/view.gd")
const Wire = preload("res://scripts/networking/wire.gd")
const Api = preload("res://scripts/networking/api.gd")
var portal := preload("res://scripts/ui/portal.gd").new()
var auto_login := true
var ui := UI.new()
var sound := preload("res://scripts/core/sound.gd").new()
var ready_button: Button
var interact: Button
var reticle: Label
var overlay := preload("res://scripts/ui/roleplay.gd").new()
var pad := preload("res://scripts/ui/mobile_pad.gd").new()
var touches: VBoxContainer
const Closet = preload("res://scripts/player/closet.gd")
var offline_look := {"body":"man"}
var offline_items := ["orange"]
var offline_balance := 0
var smoke_time := 0.
var view := View.new()
var c := view.controls
var api: Api
var wire: Wire
var hud := Control.new()
var status: Label
var diagnostic: Label
var debug := false
var chat: Array[String] = []
var busy := false
var muted := false
var screen := ""
var pending_id := 0
var retries := 0

func t(ru: String,en: String) -> String:
	return en if ui.english else ru

func launch(w: Wire, a: Api) -> void:
	wire = w
	api = a
	ui.english = api.config.get_value("game","en",false)
	c.sensitivity = api.config.get_value("game","sensitivity",.004)
	view.fov = api.config.get_value("game","fov",65.)
	view.snowfall = api.config.get_value("game","snow",true)
	c.invert_y = api.config.get_value("game","invert",false)
	debug = api.config.get_value("game","debug",false)
	muted = api.config.get_value("game","mute",false)
	Engine.max_fps = api.config.get_value("game","fps",Engine.max_fps)
	auto_login = api.config.get_value("game","auto",true)
	api.load_account()
	view.wire = w
	add_child(sound)
	sound.setup(api.config)
	add_child(ui)
	view.quality = api.config.get_value("game","quality",1 if ui.mobile else 3)
	add_child(view)
	ui.base.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.touch = ui.mobile or "--touch" in OS.get_cmdline_user_args()
	hud.add_child(c)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.action.connect(action)
	status = ui.label(hud,"",20,UI.ICE,true)
	status.position = Vector2(30,26)
	status.add_theme_stylebox_override("normal",ui.panel(Color("0b2039de")))
	reticle = ui.label(hud,"·",46,Color.WHITE,true)
	reticle.add_theme_color_override("font_outline_color",UI.DARK)
	reticle.add_theme_constant_override("outline_size",5)
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diagnostic = ui.label(hud,"",16,UI.GOLD)
	diagnostic.add_theme_stylebox_override("normal",ui.panel(UI.DARK))
	diagnostic.position = Vector2(30,100)
	ui.base.add_child(overlay)
	overlay.setup(self)
	setup_nav()
	wire.snapshot.connect(view.snapshot)
	wire.notice.connect(receive)
	multiplayer.connection_failed.connect(disconnected)
	multiplayer.server_disconnected.connect(disconnected)
	view.lost.connect(disconnected)
	view.changed.connect(transition)
	ui.base.move_child(hud,0)
	ui.base.add_child(portal)
	portal.setup(self)
	ui.base.add_child(pad)
	pad.setup(self)
	ui.base.move_child(ui.toast,-1)
	home()
	var args := OS.get_cmdline_user_args()
	if "--experience" in args:
		var tester := preload("res://tests/experience.gd").new()
		await tester.run(self)
		return
	if "--fitting-test" in args and "--experience" not in args:
		await preload("res://tests/fitting.gd").new().run(self)
		return
	if "--female-preview" in args:
		portal.body_type = "woman"
		login_page(true)
	elif "--register-preview" in args: login_page(true)
	elif "--login-preview" in args: login_page()
	elif "--options-preview" in args: settings()
	elif "--server-preview" in args:
		login_page()
		portal.servers()
	elif "--account-test" in args and "--local" in args and not api.pinned:
		await account_test()
		return
	elif (args.is_empty() or args==PackedStringArray(["--local"])) and auto_login and api.saved!="": play_online()
	if "--walk" in args: walk()
	if "--guest" in args: auth_guest()
	if "--preview" in args:
		debug = false
		await get_tree().create_timer(.7).timeout
		resume()
		match args[args.find("--preview")+1]:
			"editor": pad.edit_layout()
			"hill":
				view.body.reset(Vector3(4.85,0,14.4),false)
				c.pitch = -.36
				c.yaw = .7
			"drifts":
				c.yaw = -1.32
				c.pitch = -.31
			"tracks":
				c.move = Vector2.UP
				await get_tree().create_timer(1.43).timeout
				c.move = Vector2.ZERO
				c.pitch = -.48
			"inventory": store()
			"map": action("map")
			"modes": modes()
			"players": action("players")
			"loading": walk()
			"wardrobe":
				offline_items = Closet.ITEMS.keys()
				offline_look = Closet.SHOW.duplicate()
				overlay.sync_slots()
				store()
			"waypoint": overlay.chart.mark(View.Layout.LAKE)
			"locations":
				action("map")
				overlay.select_place(["Северный каток",View.Layout.LAKE])
			"bonus":
				settings()
				portal.settings(3)
			"shop": overlay.shop_page()
			"caster":
				offline_look = Closet.SHOW.duplicate()
				offline_look.body = "woman"
				overlay.shop_page()
				overlay.department = 6
				overlay.inspect_item = "nova"
			"try":
				overlay.shop_page()
				overlay.inspect_item = "parka"
			"pause": pause()
			"ride": view.mount(1)
			"pov": action("pov")
			"deer": view.mount(2)
	if "--shot" in args:
		await get_tree().create_timer(2.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/screen.png"))
		get_tree().quit()

func setup_nav() -> void:
	if is_instance_valid(touches): touches.queue_free()
	touches = VBoxContainer.new()
	hud.add_child(touches)
	touches.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	touches.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	touches.grow_vertical = Control.GROW_DIRECTION_BEGIN
	touches.offset_right = -55
	touches.offset_bottom = -104
	touches.add_theme_constant_override("separation",10)
	interact = ui.button(touches,"",action.bind("use"),true,65)

func loading() -> void:
	show_page("loading")
	var keys := ["W A S D","Shift  /  Ctrl","Пробел","ПКМ","V","E  /  F","I  /  M","T  /  Esc"]
	var captions := ["Движение","Бег и приседание","Прыжок","Осмотр","Сменить вид","Действие и снежок","Инвентарь и карта","Чат и меню"]
	if ui.english:
		keys = ["W A S D","Shift / Ctrl","Space","RMB","V","E / F","I / M","T / Esc"]
		captions = ["Move","Run and crouch","Jump","Look around","Switch view","Use and throw","Inventory and map","Chat and menu"]
	if c.touch:
		keys = ["◉","↔","1P / 3P","•••",t("Действие","Action")]
		captions = ["Левый стик для движения","Свайп для осмотра","Переключение камеры","Меню и инвентарь","Снежок или посадка"] if not ui.english else ["Left stick to move","Swipe to look","Toggle camera","Menu and inventory","Throw or ride"]
		keys.append(t("Чат","Chat"))
		captions.append(t("Коснитесь слева вверху","Tap the top left corner"))
	else:
		keys.append("Tab  /  1–9, 0")
		captions.append(t("Игроки и быстрые слоты","Players and quick slots"))
	ready_button = portal.welcome(keys,captions)
	ready_button.disabled = true

func loaded() -> void:
	if screen!="loading": return
	ready_button.text = t("Войти в мир","Enter world")
	ready_button.disabled = false

func show_page(key: String) -> void:
	portal.close()
	screen = key
	overlay.change()
	c.active = false
	c.pressed = false
	c.move = Vector2.ZERO
	c.finger = -1
	c.look_id = -1
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.hide()
	ui.clear()

func heading(title: String) -> void:
	ui.label(ui.pane,"W I N T E R L A N D    /    O N L I N E",15,UI.GOLD,true)
	ui.label(ui.pane,title,34,Color.WHITE,true)

func home() -> void:
	pending_id += 1
	if view.online or multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		wire.link.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	api.generation += 1
	api.token = ""
	api.refresh = ""
	retries = 0
	api.profile.clear()
	view.menu()
	chat.clear()
	overlay.slots.clear()
	show_page("home")
	var line := ui.row(ui.pane)
	var logo := TextureRect.new()
	logo.texture = preload("res://assets/icons/star.svg")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.custom_minimum_size = Vector2(40,40)
	line.add_child(logo)
	ui.label(line,t("С Н Е Ж Н О Г О Р С К","S N O W T O W N"),16,UI.GOLD,true)
	var title := ui.label(ui.pane,"WinterLand",67,Color.WHITE,true)
	title.add_theme_color_override("font_shadow_color",Color("122b46"))
	title.add_theme_constant_override("shadow_offset_y",5)
	var sub := ui.label(ui.pane,"O  N  L  I  N  E",23,UI.GOLD,true)
	sub.custom_minimum_size.y = 76
	sub.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if api.saved!="":
		ui.label(ui.pane,api.account.left(18)+"   ·   "+api.SERVERS[api.server_id].name,17,UI.ICE,true)
	ui.button(ui.pane,t("Играть онлайн","Play online"),play_online,true,62)
	if api.saved!="": ui.button(ui.pane,t("Сменить аккаунт","Switch account"),switch_account,false,46)
	ui.button(ui.pane,t("Прогулка без сети","Offline walk"),walk,false,58)
	var r := ui.row(ui.pane)
	ui.button(r,t("Настройки","Settings"),settings,false,48)
	ui.button(r,t("Выход","Quit"),get_tree().quit,false,48)

func switch_account() -> void:
	api.forget()
	home()
	login_page()

func play_online() -> void:
	if api.saved=="":
		login_page()
		return
	if busy: return
	busy = true
	var attempt := pending_id
	loading()
	var ticket := await api.restore()
	busy = false
	if attempt!=pending_id: return
	if ticket.is_empty():
		home()
		if api.saved=="": login_page()
		ui.say(t("Не удалось восстановить вход","Could not resume session"))
	else: connect_world(ticket)

func login_page(signup := false) -> void:
	show_page("login")
	portal.login(signup)

func account_test() -> void:
	settings()
	for tab in 4:
		portal.settings(tab)
		await get_tree().process_frame
	login_page(true)
	portal.nick.text = "Test"
	portal.servers()
	portal.choose("ru1")
	assert(portal.nick.text=="Test")
	portal.login(false)
	portal.card.get_node("AutoLogin").pressed.emit()
	portal.card.get_node("AutoLogin").pressed.emit()
	assert(auto_login)
	home()
	if "--restore-test" in OS.get_cmdline_user_args():
		var label: String = api.account
		await play_online()
		await get_tree().create_timer(1.).timeout
		if screen=="loading" and not ready_button.disabled and label!="" and label==api.account and api.token!="":
			resume()
			action("chat")
			if screen!="chat": get_tree().quit(2); return
			send("Привет, как дела?")
			await get_tree().create_timer(.6).timeout
			if chat.is_empty() or not chat[-1].ends_with("Привет, как дела?"):
				print("CHAT FAILED")
				get_tree().quit(3)
				return
			if gear().get("body")!="woman" or gear().get("top")!="varsity" or gear().get("cast")!="nova" or not bonus_taken():
				print("RESTORE WARDROBE FAILED")
				get_tree().quit(6)
				return
			print("WARDROBE RESTORED ",gear()," ",balance())
			if "--shot" in OS.get_cmdline_user_args():
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/Ready/Players/tags.png"))
			action("players")
			await get_tree().create_timer(1.3).timeout
			print("TABLE ",wire.directory.size()," RADAR ",wire.radar.size()," NEAR ",view.state.players.size())
			if not wire.directory.has(multiplayer.get_unique_id()) or wire.radar.is_empty():
				get_tree().quit(4)
				return
			print("MY FLAKES ",wire.directory[multiplayer.get_unique_id()][2])
			resume()
			print("CHAT OK, HP ",view.state.get("hp",-1),", ONLINE ",view.state.get("online",-1))
			if "--shot" in OS.get_cmdline_user_args():
				action("players")
				await get_tree().create_timer(.55).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/Ready/Players/tab.png"))
				action("map")
				overlay.chart.mark(View.Layout.LAKE)
				await get_tree().create_timer(.4).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/Ready/Players/map.png"))
				resume()
				await get_tree().create_timer(.3).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/Ready/Players/chat.png"))
			await get_tree().create_timer(2.4).timeout
			if view.state.players[multiplayer.get_unique_id()][9]!="":
				print("CHAT BUBBLE FAILED")
				get_tree().quit(7)
				return
			print("BUBBLE EXPIRED")
			emote()
			await get_tree().create_timer(.3).timeout
			if not view.hero.smoking:
				get_tree().quit(8)
				return
			action("throw")
			await get_tree().create_timer(.27).timeout
			if view.spheres.is_empty() or view.spheres[0].get_meta("style","")!="nova":
				get_tree().quit(9)
				return
			print("PASS synced RP emote and snow effect")
			print("RESTORE OK ",label)
			switch_account()
			api.load_account()
			get_tree().quit(0 if api.saved.is_empty() else 1)
			return
	else:
		var label := "Ice"+Crypto.new().generate_random_bytes(5).hex_encode()
		portal.body_type = "woman"
		await authenticate(label+"@example.org",Crypto.new().generate_random_bytes(14).hex_encode(),label,true)
		if api.account==label:
			if not await preload("res://tests/closet.gd").new().run(self):
				print("FAILED wardrobe ",api.error)
				get_tree().quit(5)
				return
			print("LOGIN OK ",label)
			get_tree().quit()
			return
	print("ACCOUNT FAILED ",api.error)
	get_tree().quit(1)

func auth_guest() -> void:
	var device: String = api.config.get_value("game","device","")
	if device.is_empty():
		device = Crypto.new().generate_random_bytes(18).hex_encode()
		save("device",device)
	authenticate("","","Frost"+device.left(6),true,device)

func authenticate(email: String,password: String,nickname: String,create: bool,device := "") -> void:
	if busy: return
	if device=="" and ("@" not in email or password.length()<8):
		ui.say(t("Проверьте почту и пароль","Check email and password"))
		return
	busy = true
	var attempt := pending_id
	loading()
	var ticket := await api.login(email,password,nickname,create,device,portal.body_type)
	busy = false
	if attempt!=pending_id: return
	if not ticket.is_empty():
		api.forget()
		save("auto",auto_login)
		if auto_login and not api.persist(nickname if create else email.get_slice("@",0)):
			ui.say(t("Не удалось сохранить вход","Could not save session"))
	connect_world(ticket)

func connect_world(ticket: Dictionary) -> void:
	if ticket.is_empty() or wire.join(ticket)!=OK:
		login_page()
		ui.say(t("Не удалось войти. Проверьте сервер и данные. ","Check server and login. ")+api.error)
		return
	ui.toast.hide()
	view.start(true)
	if screen!="loading": resume()

func disconnected() -> void:
	if not view.playing or screen=="lost": return
	view.online = false
	view.playing = false
	wire.link.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	show_page("lost")
	heading(t("Восстановление","Reconnecting"))
	if retries<3:
		retries += 1
		ui.label(ui.pane,t("Повторное подключение ","Retry ")+str(retries)+" / 3")
		retry_later(pending_id,retries)
	else:
		ui.label(ui.pane,t("Проверьте подключение к сети","Check network connection"))
		ui.button(ui.pane,t("Подключиться","Reconnect"),reconnect,true)
	ui.button(ui.pane,t("В главное меню","Main menu"),home)

func retry_later(attempt: int,wait: int) -> void:
	await get_tree().create_timer(wait*1.5).timeout
	if screen=="lost" and attempt==pending_id: reconnect()

func reconnect() -> void:
	if busy: return
	busy = true
	var ticket := await api.ticket()
	busy = false
	if screen=="lost":
		if ticket.is_empty():
			screen = "retry"
			view.playing = true
			disconnected()
			return
		view.menu()
		connect_world(ticket)

func walk() -> void:
	loading()
	view.start(false)
	offline_look = api.config.get_value("game","look",{"body":portal.body_type})
	offline_items = api.config.get_value("game","items",["orange"])
	offline_balance = api.config.get_value("game","balance",0)
	if api.config.has_section_key("game","coat") and not api.config.has_section_key("game","look"):
		var old: String = api.config.get_value("game","coat")
		if old in View.COLORS:
			offline_look.top = old
			offline_items = View.COLORS.keys()
	view.hero.dress(offline_look)
	await get_tree().process_frame
	loaded()

func resume() -> void:
	portal.close()
	screen = "play"
	if overlay.slots.is_empty(): overlay.sync_slots()
	overlay.change()
	ui.pane.hide()
	ui.shade.hide()
	hud.show()
	if view.first and not c.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	c.active = true
	c.queue_redraw()

func back() -> void:
	if view.playing: resume()
	else: home()

func pause() -> void:
	overlay.pause_index = 0
	show_page("pause")
	ui.pane.hide()
	ui.shade.hide()

func leave() -> void:
	wire.action("exit")
	resume()

func modes() -> void:
	show_page("modes")
	ui.pane.hide()
	ui.shade.hide()

func queue(mode: String) -> void:
	wire.action("queue",mode)
	resume()

func transition() -> void:
	if view.online and api.saved!="" and view.state.get("players",{}).has(multiplayer.get_unique_id()):
		var label: String = view.state.players[multiplayer.get_unique_id()][4]
		if label!=api.account: api.persist(label)
	retries = 0
	if view.phase=="results":
		show_page("results")
		ui.pane.hide()
		ui.shade.hide()
	elif screen=="loading": loaded()
	elif view.phase=="city" and screen!="store":
		resume()
	if view.online:
		wire.action("coat")
		if view.phase=="city" and screen!="loading": await api.wardrobe("")

func store() -> void:
	show_page("store")
	ui.pane.hide()
	ui.shade.hide()

func ride(kind: int) -> void:
	if view.mount(kind): resume()
	else: ui.say(t("Остановитесь на свободном месте","Stop in an open area"))

func gear() -> Dictionary:
	return api.profile.get("profile",{}).get("gear",{"body":"man"}) if view.online else offline_look

func balance() -> int:
	return int(api.profile.get("flakes",0)) if view.online else offline_balance

func bonus_taken() -> bool:
	return api.profile.get("profile",{}).get("welcomeBonus",false) if view.online else api.config.get_value("game","bonus",false)

func bonus() -> void:
	if busy or bonus_taken() or not view.playing: return
	if view.online:
		busy = true
		var ok := await api.wardrobe("",false,"",true)
		busy = false
		if not view.online: return
		if not ok or not bonus_taken():
			ui.say(t("Не удалось получить бонус. Проверьте обновление сервера","Bonus unavailable. Check server version"))
			return
		wire.action("coat")
	else:
		offline_balance += 1000000
		api.config.set_value("game","bonus",true)
		save("balance",offline_balance)
	if screen=="settings": portal.settings(3)
	ui.say(t("Баланс  ","Balance  ")+Closet.number(balance())+" ❄")

func wear(id: String,remove := false) -> void:
	if busy or not Closet.ITEMS.has(id): return
	var slot: String = Closet.ITEMS[id][0]
	if not view.online:
		if id not in offline_items:
			var price: int = Closet.ITEMS[id][1]
			if remove or offline_balance<price:
				ui.say(t("Недостаточно снежинок","Not enough flakes"))
				return
			offline_balance -= price
			offline_items.append(id)
			api.config.set_value("game","balance",offline_balance)
			api.config.set_value("game","items",offline_items)
		if remove: offline_look.erase(slot)
		else: offline_look[slot] = id
		save("look",offline_look)
		view.hero.dress(offline_look)
	else:
		busy = true
		var ok := await api.wardrobe(id,remove)
		busy = false
		if not view.online: return
		if ok and ((gear().get(slot,"")==id)!=remove):
			wire.action("coat")
		else:
			ui.say(t("Проверьте баланс и версию сервера","Check your balance and server version"))
			return
	overlay.sync_slots()

func emote() -> void:
	if view.online: wire.action("emote")
	else: smoke_time = 6.
	resume()

func save(key: String,value: Variant) -> void:
	api.config.set_value("game",key,value)
	api.config.save(api.config_path)

func settings() -> void:
	show_page("settings")
	portal.settings()

func receive(line: String) -> void:
	if muted: return
	chat.append(line)
	overlay.chat_age = 0.
	if chat.size()>40: chat.pop_front()

func action(op: String) -> void:
	match op:
		"menu": pause()
		"debug": debug = not debug
		"pov":
			view.toggle_pov()
			if not c.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if view.first else Input.MOUSE_MODE_VISIBLE
		"use","throw":
			sound.chime.play()
			if view.world.rescue: wire.action("use")
			elif op=="throw": view.snowball()
			elif view.body.ride: ride(0)
			elif view.nearest(): ride(view.nearest())
			else: view.snowball()
		"store": store()
		"map":
			show_page("map")
			ui.pane.hide()
			ui.shade.hide()
		"players":
			show_page("players")
			ui.pane.hide()
			ui.shade.hide()
		"chat":
			if not view.online or view.state.is_empty():
				ui.say(t("Доступно в сетевой игре","Online only"))
				return
			if muted:
				muted = false
				save("mute",false)
			overlay.chat()

func send(line: String) -> void:
	if view.online and not line.strip_edges().is_empty(): wire.action("chat",line)
	resume()

func _input(e: InputEvent) -> void:
	if pad.pointer(e) or overlay.pointer(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if screen=="map" and overlay.finder.has_focus() and e.keycode!=KEY_ESCAPE: return
		if screen=="map" and overlay.map_key(e.keycode):
			get_viewport().set_input_as_handled()
			return
		if screen=="shop" and overlay.inspect_item!="" and e.keycode==KEY_ENTER:
			overlay.purchase()
			get_viewport().set_input_as_handled()
			return
		if screen=="pause" and overlay.pause_key(e.keycode):
			get_viewport().set_input_as_handled()
			return
		if (screen=="players" and e.keycode==KEY_TAB) or (screen=="store" and e.keycode==KEY_I) or (screen=="map" and e.keycode==KEY_M):
			get_viewport().set_input_as_handled()
			resume()
			return
		if c.active and e.keycode>=KEY_0 and e.keycode<=KEY_9:
			get_viewport().set_input_as_handled()
			overlay.use((e.keycode-KEY_0+9)%10)
			return
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE and not c.active:
		get_viewport().set_input_as_handled()
		if screen=="results": leave()
		elif overlay.inspect_item!="":
			overlay.inspect_item = ""
			overlay.fitting.hide()
		elif portal.modal: portal.dismiss()
		elif screen in ["lost","loading"]: home()
		else: back()

func _process(_delta: float) -> void:
	if not view.online and view.playing:
		smoke_time = maxf(0.,smoke_time-_delta)
		view.hero.smoking = smoke_time>0.
	if not hud.visible: return
	touches.visible = screen=="play" and not c.touch
	if ui.mobile:
		var inset := float(DisplayServer.get_display_safe_area().position.x)*hud.size.x/DisplayServer.screen_get_size().x
		status.position.x = maxf(32,inset+14)
		touches.offset_right = -maxf(55,inset+15)
	var s := view.state
	var info := t("Снежногорск","Snowtown")
	if view.body.ride: info += "    ·    "+str(roundi(view.body.v.length()*3.6))+" "+t("км/ч","km/h")
	elif Vector2(view.body.p.x,view.body.p.z).distance_to(View.Layout.LAKE)<27: info = t("Северный каток","North rink")
	if view.online and not s.is_empty():
		match s.phase:
			"wait": info = t("Сбор игроков    ","Gathering    ")+str(s.count)+(" / 5" if s.mode=="rescue" else " / 2+")
			"start": info = t("Старт через  ","Starts in  ")+str(s.seconds)
			"play":
				info = "%02d:%02d    " % [s.seconds/60,s.seconds%60]
				if s.mode=="battle": info += t("Красные  %d   /   %d  Синие","Red  %d   /   %d  Blue") % s.scores
				else:
					var me: Array = s.players[multiplayer.get_unique_id()]
					info += t("Морок  ·  Погасите маяки","Wraith  ·  Dim the lights") if me[5]==2 else t("Хранитель  ·  Зажгите маяки","Keeper  ·  Light the beacons")
					if me[6]>0: info = t("Вы замёрзли","Frozen")+"  "+str(ceili(me[6]/30.))
					info += "    "+str(int(s.lit&1)+int((s.lit>>1)&1)+int((s.lit>>2)&1)+int((s.lit>>3)&1))+" / 4"
	status.text = info
	status.reset_size()
	status.visible = view.phase!="city" or view.body.ride!=0
	status.position = Vector2((hud.size.x-status.size.x)/2,26 if status.size.x<380 else 221)
	diagnostic.position = Vector2(26,230)
	reticle.visible = view.first or (view.phase=="play" and not view.world.rescue)
	reticle.position = (hud.size-reticle.size)/2
	interact.visible = c.touch or view.body.ride!=0 or view.nearest()!=0 or view.world.rescue
	if view.world.rescue:
		interact.text = t("Действие","Use")
		if s.get("cd",0)>0: interact.text = "%.1f" % (s.cd/30.)
	elif view.body.ride: interact.text = t("Сойти","Dismount")
	elif view.nearest(): interact.text = t("За руль","Drive") if view.nearest()==1 else t("Оседлать","Ride")
	else: interact.text = t("Снежок","Snowball")
	diagnostic.visible = debug
	if debug:
		diagnostic.text = "%d FPS   %d MB   %d draws   %d objects   %d µs" % [Engine.get_frames_per_second(),OS.get_static_memory_usage()/1048576,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.OBJECT_COUNT),s.get("us",0)]
