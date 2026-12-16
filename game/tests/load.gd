extends SceneTree
# Один процесс, отдельное ENet-соединение и SceneMultiplayer для каждого участника.
const Api = preload("res://scripts/networking/api.gd")
const Wire = preload("res://scripts/networking/wire.gd")
var peers: Array[Node] = []
var last := {}
var frames := {}
var gaps := 0
var peak := 0
var wire_bytes := 0
var phase_start := 0
var step := 0
var total := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	total = int(OS.get_cmdline_user_args()[0])
	if total not in [5,10,25,50,100]:
		quit(2)
		return
	for i in total:
		add_guest(i)
		await create_timer(.11).timeout
	await create_timer(2.).timeout
	phase_start = Time.get_ticks_msec()
	wire_bytes = 0
	gaps = 0
	peak = 0
	frames.clear()
	await create_timer(8.).timeout
	var minimum := 10000
	for i in total: minimum = mini(minimum,frames.get(i,0))
	print("LOAD ",JSON.stringify({"n":total,"seen":frames.size(),"min_frames":minimum,"gaps":gaps,"peak_us":peak,"payload_kib_s":wire_bytes/8192}))
	for w: Wire in peers: w.link.close()
	await create_timer(.2).timeout
	quit(0 if minimum>=80 else 1)

func add_guest(i: int) -> void:
	var branch := Node.new()
	branch.name = "Peer"+str(i)
	root.add_child(branch)
	set_multiplayer(SceneMultiplayer.new(),branch.get_path())
	var game := Node.new()
	game.name = "Winter"
	branch.add_child(game)
	var wire := Wire.new()
	wire.name = "Wire"
	game.add_child(wire)
	var api := Api.new()
	game.add_child(api)
	api.configure("localhost")
	var t := await api.login("","","Bench"+str(i),true,"winter_load_local_"+str(i))
	if t.is_empty() or t.host!="127.0.0.1": return
	wire.snapshot.connect(record.bind(i,wire))
	wire.join(t)
	peers.append(wire)

func record(data: Dictionary,i: int,wire: Wire) -> void:
	if last.has(i) and data.tick-last[i]>2: gaps += 1
	frames[i] = frames.get(i,0)+1
	last[i] = data.tick
	peak = maxi(peak,data.us)
	if i%5==0:
		data.players = PackedByteArray()
		wire_bytes += (var_to_bytes(data).size()+wire.last_bytes)*5

func _physics_process(_dt: float) -> bool:
	step += 1
	for w: Wire in peers:
		if w.link.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
			w.controls.rpc_id(1,step,Vector2.from_angle(step*.046+w.get_index()),1,0.)
	return false
