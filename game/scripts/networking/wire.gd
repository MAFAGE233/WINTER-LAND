extends Node
signal incoming(peer: int, op: String, value: String)
signal stick(peer: int, seq: int, move: Vector2, flags: int, yaw: float)
signal snapshot(state: Dictionary)
signal notice(line: String)
const Codec = preload("res://scripts/networking/codec.gd")
var roster := {}
var directory := {}
var radar := {}
var credential := ""

func _ready() -> void:
	multiplayer.connected_to_server.connect(authorize)

func authorize() -> void:
	if not credential.is_empty(): action("auth",credential)
	credential = ""

var last_bytes := 0
var link := ENetMultiplayerPeer.new()

func host(port: int) -> Error:
	multiplayer.server_relay = false
	var bind := OS.get_environment("GAME_BIND")
	if bind!="": link.set_bind_ip(bind)
	var e := link.create_server(port,120)
	if e==OK: multiplayer.multiplayer_peer = link
	return e

func join(t: Dictionary) -> Error:
	link = ENetMultiplayerPeer.new()
	var e := link.create_client(t.host,int(t.port))
	if e==OK:
		multiplayer.multiplayer_peer = link
		credential = t.ticket
		roster.clear()
		directory.clear()
		radar.clear()
	return e

func action(op: String, value := "") -> void:
	command.rpc_id(1,op,value)

@rpc("any_peer","call_remote","reliable")
func command(op: String, value: String) -> void:
	if multiplayer.is_server() and op.length()<16 and value.length()<=150:
		incoming.emit(multiplayer.get_remote_sender_id(),op,value)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func controls(seq: int, move: Vector2, flags: int, yaw: float) -> void:
	if multiplayer.is_server() and move.is_finite() and is_finite(yaw):
		stick.emit(multiplayer.get_remote_sender_id(),seq,move.limit_length(),flags&15,wrapf(yaw,-PI,PI))

@rpc("authority","call_remote","unreliable_ordered",2)
func sync(state: Dictionary) -> void:
	last_bytes = state.players.size()
	state.players = Codec.decode(state.players,roster)
	var positions: PackedInt32Array = state.get("radar",PackedInt32Array())
	if state.mode!="city" or positions.size()>0: radar.clear()
	for i in range(0,positions.size(),3):
		radar[positions[i]] = Vector2(positions[i+1],positions[i+2])*.1
	snapshot.emit(state)

@rpc("authority","call_remote","reliable")
func names(data: Dictionary) -> void:
	if data.has(-1): directory = data[-1]
	else: roster = data

@rpc("authority","call_remote","reliable")
func message(line: String) -> void:
	notice.emit(line)
