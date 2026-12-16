extends Node

var config_path := "user://winter.cfg"
var config := ConfigFile.new()
var token := ""
var refresh := ""
var expires := 0
const Endpoint = preload("res://scripts/networking/endpoint.gd")
var base := Endpoint.URL
var manager := Endpoint.URL+"/manager"
var pinned := true
var port := 24680
var error := ""
var profile: Dictionary = {}

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--account-test" in args: config_path = "user://winter-test.cfg"
	elif "--experience" in args: config_path = "user://winter-experience.cfg"
	elif "--fitting-test" in args: config_path = "user://winter-fitting-test.cfg"
	config.load(config_path)
	if config.has_section_key("online","url"): config.erase_section_key("online","url")
	select_server(str(config.get_value("online","server","ru1")))
	if "--vps-loopback-test" in args:
		base = "https://127.0.0.1:18443"
		manager = base+"/manager"
		pinned = true
	elif "--probe" in args or "--local" in args or "--rescue-test" in args or "--reconnect-test" in args or OS.get_cmdline_args().has("res://tests/load.gd"):
		configure("localhost")
	if "--server" in args or OS.has_feature("dedicated_server"):
		pinned = false
		base = OS.get_environment("NAKAMA_URL") if OS.has_environment("NAKAMA_URL") else "http://127.0.0.1:7350"
		manager = OS.get_environment("MANAGER_URL") if OS.has_environment("MANAGER_URL") else "http://127.0.0.1:7355"
		if OS.has_environment("GAME_PORT"): port = int(OS.get_environment("GAME_PORT"))

const SERVERS := {"ru1":{"name":"Russia #1","url":Endpoint.URL}}
var server_id := "ru1"
var saved := ""
var account := ""
var cache_path := ""
var generation := 0

func select_server(id: String) -> void:
	server_id = id if SERVERS.has(id) else "ru1"
	base = SERVERS[server_id].url
	manager = base+"/manager"
	config.set_value("online","server",server_id)

func configure(input: String) -> void:
	if input=="localhost":
		pinned = false
		base = "http://127.0.0.1:7350"
		manager = "http://127.0.0.1:7355"

func cache_key() -> PackedByteArray:
	return ("winterland/"+OS.get_unique_id()+base).sha256_buffer()

func load_account() -> void:
	saved = ""
	account = ""
	cache_path = config_path+"-session-"+base.sha256_text().left(12)+".bin"
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(cache_path) and cfg.load_encrypted(cache_path,cache_key())==OK:
		saved = cfg.get_value("login","refresh","")
		account = cfg.get_value("login","name","")

func forget() -> void:
	saved = ""
	account = ""
	if cache_path!="" and FileAccess.file_exists(cache_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_path))

func persist(label: String) -> bool:
	if refresh=="" or cache_path=="": return false
	var cfg := ConfigFile.new()
	cfg.set_value("login","refresh",refresh)
	cfg.set_value("login","name",label)
	if cfg.save_encrypted(cache_path,cache_key())!=OK: return false
	saved = refresh
	account = label
	return true

func restore() -> Dictionary:
	refresh = saved
	if not await valid_session(): return {}
	await wardrobe("")
	if token=="": return {}
	return await ticket()

func post(url: String, data: Variant, auth := "") -> Dictionary:
	error = ""
	var h := HTTPRequest.new()
	add_child(h)
	h.timeout = 8.
	if pinned and url.begins_with(base+"/"):
		var chain := X509Certificate.new()
		if chain.load_from_string(Endpoint.CA)!=OK:
			error = "TLS"
			h.queue_free()
			return {}
		h.set_tls_options(TLSOptions.client(chain,Endpoint.CERT_NAME))
		h.max_redirects = 0
	var headers := PackedStringArray(["Content-Type: application/json"])
	if auth!="": headers.append("Authorization: "+auth)
	if h.request(url,headers,HTTPClient.METHOD_POST,JSON.stringify(data))!=OK:
		h.queue_free()
		return {}
	var response: Array = await h.request_completed
	h.queue_free()
	if response[1]!=200:
		error = "HTTP %d" % response[1]
		return {}
	var bytes: PackedByteArray = response[3]
	var body: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	return body if body is Dictionary else {}

func login(email: String, password: String, nickname: String, create: bool, device := "", body_type := "") -> Dictionary:
	var attempt := generation
	var path := "email"
	var data := {"email":email.strip_edges(),"password":password}
	if device!="":
		path = "device"
		data = {"id":device}
	var url := base+"/v2/account/authenticate/"+path+"?create="+("true" if create else "false")
	if create and nickname!="": url += "&username="+nickname.uri_encode()
	var response := await post(url,data,"Basic "+Marshalls.utf8_to_base64("winterclient:"))
	if attempt!=generation or not response.has("token"): return {}
	refresh = ""
	remember(response)
	await wardrobe("",false,body_type if create else "")
	return await ticket()

func remember(response: Dictionary) -> void:
	token = response.token
	refresh = response.get("refresh_token",refresh)
	expires = Time.get_ticks_msec()+45000

func valid_session() -> bool:
	if token!="" and Time.get_ticks_msec()<expires: return true
	if refresh=="": return false
	var attempt := generation
	var update := refresh==saved
	var result := await post(base+"/v2/account/session/refresh",{"token":refresh},"Basic "+Marshalls.utf8_to_base64("winterclient:"))
	if attempt!=generation: return false
	if not result.has("token"):
		if update and error in ["HTTP 401","HTTP 403"]: forget()
		return false
	remember(result)
	if update and saved!="": persist(account)
	return true

func ticket() -> Dictionary:
	if not await valid_session(): return {}
	return await post(manager+"/ticket",{"protocol":3},"Bearer "+token)

func wardrobe(color: String,remove := false,body_type := "",bonus := false) -> bool:
	var attempt := generation
	if not await valid_session(): return false
	var req := {"coat":color,"remove":remove,"body":body_type,"bonus":bonus}
	var r := await post(base+"/v2/rpc/profile",JSON.stringify(req),"Bearer "+token)
	if not r.has("payload") or generation!=attempt: return false
	profile = JSON.parse_string(r.payload)
	return true

func internal(path: String, data: Dictionary) -> Dictionary:
	data.port = port
	return await post(manager+path,data,"Bearer "+OS.get_environment("MANAGER_KEY"))

func reward(uid: String, id: String, win: bool, points: int, mode: String) -> bool:
	for attempt in 3:
		var r := await post(base+"/v2/rpc/award?unwrap&http_key="+OS.get_environment("HTTP_KEY"),{"uid":uid,"id":id,"win":win,"points":points,"mode":mode})
		if r.has("balance"): return true
		await get_tree().create_timer(.5).timeout
	push_error("Result not saved: "+id)
	return false
