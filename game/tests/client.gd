extends Node
const Api = preload("res://scripts/networking/api.gd")
const Wire = preload("res://scripts/networking/wire.gd")
var wire: Wire
var who := ""
var state: Dictionary = {}
var seq := 0
var chat := false
var joined := false
var moved := false
var result := false
var returned := false
var first := Vector3.ZERO
var mode := "battle"

func run(w: Wire, api: Api, id: String) -> void:
	wire = w
	who = id
	wire.snapshot.connect(update)
	wire.notice.connect(func(line: String) -> void:
		if "hello" in line and not who in line: chat = true)
	get_tree().create_timer(345. if "--full" in OS.get_cmdline_user_args() else 42.).timeout.connect(func() -> void:
		print("FAIL ",who," ",joined," ",moved," ",chat," ",result," ",returned)
		get_tree().quit(1))
	var t := await api.login("","",id,true,"winter_test_device_"+id)
	if t.is_empty():
		print("AUTH FAIL ",api.error)
		get_tree().quit(1)
		return
	wire.join(t)

func update(s: Dictionary) -> void:
	state = s
	var id := multiplayer.get_unique_id()
	if s.phase=="city" and result and not returned:
		returned = true
		print("RETURN ",who," moved=",moved," chat=",chat)
		if chat and moved:
			await get_tree().create_timer(.2).timeout
			print("PASS ",who)
			get_tree().quit()
		return
	if "--map-visitor" in OS.get_cmdline_user_args():
		if not joined:
			joined = true
			wire.action("coat")
			wire.action("chat","На старте")
			await get_tree().create_timer(21.).timeout
			print("MAP VISITOR ",who)
			get_tree().quit()
		return
	if not joined and s.players.size()<2: return
	if not joined:
		joined = true
		first = s.players[id][0]
		wire.action("chat","hello "+who)
		print("SEEN ",who)
	if not moved and s.phase=="city" and first.distance_to(s.players[id][0])>1.0:
		moved = true
		wire.action("queue",mode)
	if s.phase=="results" and not result:
		print("RESULT ",s.scores," points ",s.players[id][7])
		result = true

func _physics_process(_dt: float) -> void:
	if state.is_empty() or returned: return
	seq += 1
	var dir := Vector2.UP if joined and not moved else Vector2.ZERO
	if "--map-visitor" in OS.get_cmdline_user_args():
		dir = (Vector2.LEFT if who=="IceRiver" else Vector2.RIGHT) if seq<300 else Vector2.ZERO
		if seq==110: wire.action("ride","1")
	var me: Array = state.players[multiplayer.get_unique_id()]
	var yaw := 0. if me[5]==1 else PI
	if state.phase=="play" and seq%18==0: wire.action("throw")
	wire.controls.rpc_id(1,seq,dir,1 if "--map-visitor" in OS.get_cmdline_user_args() else 0,yaw)
