extends Node
const Wire = preload("res://scripts/networking/wire.gd")
const Api = preload("res://scripts/networking/api.gd")
var step := 0
var before := Vector3.ZERO
var wire: Wire
var api: Api
var seq := 0
var origin := Vector3.ZERO

func launch(w: Wire,a: Api) -> void:
	wire = w
	api = a
	wire.snapshot.connect(check)
	get_tree().create_timer(25.).timeout.connect(func() -> void: get_tree().quit(1))
	var t := await api.login("","","Returner",true,"winter-reconnect-test")
	if not t.is_empty(): wire.join(t)

func check(s: Dictionary) -> void:
	var p: Vector3 = s.players[multiplayer.get_unique_id()][0]
	if step==0:
		origin = p
		step = 1
	elif step==1:
		seq += 1
		wire.controls.rpc_id(1,seq,Vector2.UP,1,0.)
		if origin.distance_to(p)>3:
			before = p
			step = 2
			resume_test.call_deferred()
	elif step==3:
		print("REJOIN ",before," -> ",p)
		if before.distance_to(p)<1.6:
			print("PASS refreshed session + resume")
			get_tree().quit()
		else: get_tree().quit(1)

func resume_test() -> void:
	wire.link.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	await get_tree().create_timer(1.7).timeout
	api.expires = 0
	var t := await api.ticket()
	if t.is_empty():
		print("REFRESH ",api.error)
		get_tree().quit(1)
		return
	step = 3
	wire.join(t)
