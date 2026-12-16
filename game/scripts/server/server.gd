extends Node
const Motion = preload("res://scripts/player/motion.gd")
const Layout = preload("res://scripts/gameplay/layout.gd")
const Api = preload("res://scripts/networking/api.gd")
const Wire = preload("res://scripts/networking/wire.gd")

class Guest:
	var uid: String
	var nick: String
	var body := Motion.new()
	var room := "city"
	var team := 0
	var score := 0
	var freeze := 0
	var hp := 100
	var hurt := -300
	var cooldown := 0
	var chatted := -60
	var last := 0
	var vehicle_tick := 0
	var flakes := -1
	var listed := -90
	var gear := {"body":"man"}
	var smoking_until := 0
	var coat := "orange"
	var pending := []
	var budget := 20
	var bubble := ""

class Match:
	var members: Array[int] = []
	var phase := "wait"
	var ticks := 0
	var scores := [0,0]
	var balls: Array[Dictionary] = []
	var id := Crypto.new().generate_random_bytes(12).hex_encode()
	var mode := "battle"
	var rescue := preload("res://scripts/horror/solstice.gd").new()
	var duration := 300
	var roster := {}

var api: Api
var wire: Wire
var guests: Dictionary[int,Guest] = {}
var rooms: Dictionary[String,Match] = {}
var pending := {}
var sleepers := {}
var tick := 0
var tick_us := 0
var round_seconds := 300

func launch(w: Wire, a: Api) -> void:
	wire = w
	api = a
	if OS.has_environment("ROUND_SECONDS"): round_seconds = clampi(int(OS.get_environment("ROUND_SECONDS")),5,300)
	if wire.host(api.port)!=OK:
		push_error("ENet bind failed")
		get_tree().quit(1)
		return
	wire.incoming.connect(command)
	wire.stick.connect(input)
	multiplayer.peer_connected.connect(func(id: int) -> void: pending[id] = tick+240)
	multiplayer.peer_disconnected.connect(depart)
	rooms.city = Match.new()
	rooms.city.id = "city"
	rooms.city.phase = "city"
	rooms.city.mode = "city"
	heartbeat()
	print("READY ENet ",api.port)

func heartbeat() -> void:
	if OS.has_environment("WINTER_WATCH"):
		var f := FileAccess.open("/tmp/winter.tick",FileAccess.WRITE)
		if f: f.close()
	for uid: String in sleepers.keys():
		if sleepers[uid].until<tick: sleepers.erase(uid)
	var result := await api.internal("/heartbeat",{"online":guests.size(),"rooms":rooms.size(),"capacity":100,"tick_us":tick_us})
	if result.is_empty(): push_warning("Manager unavailable")

func depart(id: int) -> void:
	pending.erase(id)
	if guests.has(id):
		var player := guests[id]
		sleepers[player.uid] = {"until":tick+900,"guest":player,"room":player.room,"room_ref":weakref(rooms[player.room])}
		leave(id)
		guests.erase(id)

func leave(id: int) -> void:
	var room := guests[id].room
	var r := rooms[room]
	r.members.erase(id)
	if r.members.is_empty() and r.phase!="city": rooms.erase(room)
	elif r.mode=="rescue" and r.phase in ["wait","start"]:
		r.phase = "wait"
		r.ticks = 0

func city(id: int) -> void:
	var g := guests[id]
	for key: String in rooms:
		var r := rooms[key]
		if r.phase=="city" and r.members.size()<50:
			g.room = key
			break
		else: g.room = ""
	if g.room=="":
		var r := Match.new()
		r.phase = "city"
		r.mode = "city"
		rooms[r.id] = r
		g.room = r.id
	var group := rooms[g.room]
	g.team = 0
	g.score = 0
	g.hp = 100
	g.freeze = 0
	g.pending.clear()
	g.body.reset(Vector3((group.members.size()%7-3)*1.25,0,13+(group.members.size()/7)%7),false)
	group.members.append(id)

func enqueue(id: int, mode: String) -> void:
	var g := guests[id]
	if rooms[g.room].phase!="city": return
	leave(id)
	var r: Match
	for candidate: Match in rooms.values():
		if candidate.mode==mode and candidate.phase in ["wait","start"] and candidate.members.size()< (16 if mode=="battle" else 5):
			r = candidate
			break
	if not r:
		r = Match.new()
		r.mode = mode
		r.duration = round_seconds if mode=="battle" else (600 if round_seconds==300 else round_seconds)
		rooms[r.id] = r
	g.room = r.id
	g.team = r.members.size()%2+1
	g.score = 0
	g.hp = 100
	g.freeze = 0
	g.pending.clear()
	g.body.reset(spawn(g.team,r.members.size()/2),true)
	r.members.append(id)
	if mode=="rescue":
		for j in r.members.size():
			var p := guests[r.members[j]]
			p.team = 1 if j>0 else 2
			p.body.reset(r.rescue.START[j],true)
			p.body.spirit = p.team==2
	if r.members.size()>=(5 if mode=="rescue" else 2) and r.phase=="wait":
		r.phase = "start"
		r.ticks = 120

func spawn(team: int, slot: int) -> Vector3:
	return Vector3((1 if slot%2 else -1)*(3.+slot*.75),0,11 if team==1 else -11)

func authenticate(id: int, ticket: String) -> void:
	if not pending.has(id) or pending[id]<0: return
	pending[id] = -pending[id]
	var t := await api.internal("/consume",{"ticket":ticket})
	if not pending.has(id): return
	if not t.has("uid"):
		wire.link.disconnect_peer(id)
		return
	for peer: int in guests.keys():
		if guests[peer].uid==t.uid:
			depart(peer)
			wire.link.disconnect_peer(peer)
	if sleepers.has(t.uid):
		var old: Dictionary = sleepers[t.uid]
		sleepers.erase(t.uid)
		var room: Match = old.room_ref.get_ref()
		if old.until>=tick and room and room.phase in ["city","play"] and room.members.size()<(50 if room.phase=="city" else 16):
			var saved: Guest = old.guest
			saved.pending.clear()
			saved.body.seq = 0
			saved.body.move = Vector2.ZERO
			saved.body.flags = 0
			saved.last = tick
			guests[id] = saved
			pending.erase(id)
			room.members.append(id)
			print("RESUME ",id)
			return
	var g := Guest.new()
	g.uid = t.uid
	g.nick = str(t.name).left(18)
	guests[id] = g
	pending.erase(id)
	city(id)
	print("JOIN ",id)

func command(id: int, op: String, arg: String) -> void:
	if op=="auth":
		authenticate(id,arg)
		return
	if not guests.has(id): return
	var g := guests[id]
	if g.budget<=0: return
	g.budget -= 1
	var r := rooms[g.room]
	match op:
		"coat":
			var data := await api.post(api.base+"/v2/rpc/appearance?unwrap&http_key="+OS.get_environment("HTTP_KEY"),{"uid":g.uid})
			if data.has("coat"): g.coat = data.coat
			if data.has("flakes"): g.flakes = int(data.flakes)
			if data.has("gear"): g.gear = data.gear
		"emote":
			if r.phase=="city": g.smoking_until = tick+180
		"directory":
			if tick-g.listed<30: return
			g.listed = tick
			var rows := {}
			for pid in guests:
				var peer := guests[pid]
				rows[pid] = [peer.nick,peer.coat,peer.flakes,rooms[peer.room].mode]
			wire.names.rpc_id(id,{-1:rows})
		"queue":
			if arg in ["battle","rescue"]: enqueue(id,arg)
		"exit":
			if r.phase!="city":
				leave(id)
				city(id)
		"chat":
			if tick-g.chatted<36: return
			var line := arg.strip_edges().replace("\n"," ").replace("\r"," ")
			if line=="" or "://" in line or "www." in line: return
			g.chatted = tick
			g.bubble = line.left(140)
			for pid in r.members: wire.message.rpc_id(pid,g.nick+"   "+line)
		"ride":
			if r.phase=="city" and tick>=g.vehicle_tick and arg in ["0","1","2"]:
				g.vehicle_tick = tick+9
				if not g.body.change_ride(int(arg)): wire.message.rpc_id(id,"Нужно больше места")
		"use":
			if r.mode=="rescue" and r.phase=="play": r.rescue.use(g,r.members,guests,tick)
		"throw":
			if r.mode=="rescue" or r.phase not in ["city","play"] or g.freeze>0 or g.cooldown>tick or g.body.ride!=0: return
			g.cooldown = tick+14
			var dir := Vector3.FORWARD.rotated(Vector3.UP,g.body.yaw)
			r.balls.append({"p":g.body.p+Vector3.UP*1.1,"v":dir*22,"owner":id,"team":g.team,"expiry":tick+43,"style":g.gear.get("cast","")})

func input(id: int, seq: int, move: Vector2, flags: int, yaw: float) -> void:
	if not guests.has(id): return
	var g := guests[id]
	if seq<=g.body.seq or g.pending.size()>4: return
	g.pending.append([seq,move,flags,yaw])
	g.last = tick

func simulate(r: Match) -> void:
	if r.phase=="start" and r.members.size()<2:
		r.phase = "wait"
		r.ticks = 0
	for id in r.members:
		var g := guests[id]
		if tick%10==0: g.budget = mini(20,g.budget+3)
		if g.hp<100 and g.freeze==0 and tick-g.hurt>=120 and tick%6==0:
			g.hp = mini(100,g.hp+2)
		if g.freeze>0:
			g.freeze -= 1
			if g.freeze==0 and g.hp==0:
				g.hp = 100
				if r.mode=="battle": g.body.reset(spawn(g.team,r.members.find(id)/2),true)
		if not g.pending.is_empty():
			g.body.callv("input",g.pending.pop_front())
		if tick-g.last>9 or ((r.phase!="city" or g.hp==0) and g.freeze>0) or r.phase not in ["city","play"]:
			g.body.move = Vector2.ZERO
			g.body.flags = 0
		g.body.step()
	if r.phase=="city":
		if not r.balls.is_empty(): battle(r)
		return
	if r.phase=="wait": return
	r.ticks -= 1
	if r.phase=="play":
		if r.mode=="battle": battle(r)
		else:
			if r.rescue.update(r.members,guests,r.ticks)!=0: r.ticks = 0
	if r.ticks>0: return
	match r.phase:
		"start":
			r.phase = "play"
			r.ticks = r.duration*30
		"play":
			r.phase = "results"
			r.ticks = 270
			if r.mode=="rescue": r.scores = [r.rescue.winner,0]
			for id in r.members:
				var g := guests[id]
				var win: bool = r.scores[g.team-1]>r.scores[2-g.team] if r.mode=="battle" else g.team==r.rescue.winner
				api.reward(g.uid,r.id,win,g.score,r.mode)
			print("RESULT ",r.mode," ",r.scores)
		"results":
			for id: int in r.members.duplicate(): city(id)
			rooms.erase(r.id)

func battle(r: Match) -> void:
	for i in range(r.balls.size()-1,-1,-1):
		var ball := r.balls[i]
		var pos: Vector3 = ball.p+ball.v/30.
		ball.p = pos
		if r.mode=="city":
			var hit: bool = pos.y<=preload("res://scripts/gameplay/snowfield.gd").height(pos) or tick>=ball.expiry or not r.members.has(ball.owner)
			if not hit:
				for id in r.members:
					if id!=ball.owner and guests[id].freeze==0 and (guests[id].body.p+Vector3.UP).distance_to(pos)<.92:
						damage(guests[id],20,12)
						hit = true
						break
			if hit: r.balls.remove_at(i)
			continue
		var gone := absf(pos.x)>17 or absf(pos.z)>17 or not r.members.has(ball.owner)
		for block: Vector2 in Layout.BLOCKS:
			if absf(pos.x-block.x)<2.13 and absf(pos.z-block.y)<.8 and pos.y<1.85: gone = true
		if not gone:
			for id in r.members:
				var target := guests[id]
				if target.freeze>0 or target.team==ball.team: continue
				if (target.body.p+Vector3.UP*1.1).distance_to(pos)<.89:
					damage(target,50,0)
					r.scores[ball.team-1] += 1
					guests[ball.owner].score += 1
					gone = true
					break
		if gone: r.balls.remove_at(i)

func damage(g: Guest,amount: int,stun: int) -> void:
	g.hurt = tick
	g.hp = maxi(0,g.hp-amount)
	g.freeze = 75 if g.hp==0 else stun

func broadcast(r: Match) -> void:
	var all := {}
	var names := {}
	var radar := PackedInt32Array()
	for id in r.members:
		var g := guests[id]
		var b := g.body
		all[id] = Wire.Codec.encode(id,b.p,b.v,b.flags,b.yaw,g.team,g.freeze,g.score)
		if tick%30==0 and r.mode=="city":
			radar.append(id)
			radar.append(roundi(b.p.x*10))
			radar.append(roundi(b.p.z*10))
		names[id] = [g.nick,g.coat,g.bubble if tick-g.chatted<120 else "",b.ride,g.gear,0 if r.mode=="rescue" and g.freeze>0 else g.hp,g.smoking_until>tick]
	var changed := r.roster != names
	if changed: r.roster = names
	var balls := PackedVector3Array()
	var styles := PackedStringArray()
	for ball in r.balls:
		if balls.size()<48:
			balls.append(ball.p)
			styles.append(ball.get("style",""))
	var connected := multiplayer.get_peers()
	for id in r.members:
		if not connected.has(id): continue
		var g := guests[id]
		if changed: wire.names.rpc_id(id,names)
		var visible := PackedByteArray()
		for peer in r.members:
			if r.phase!="city" or g.body.p.distance_squared_to(guests[peer].body.p)<900: visible.append_array(all[peer])
		var subset := balls
		var colors := styles
		if r.mode=="city":
			subset = PackedVector3Array()
			colors = PackedStringArray()
			for i in balls.size():
				if g.body.p.distance_squared_to(balls[i])<900:
					subset.append(balls[i])
					colors.append(styles[i])
					if subset.size()==5: break
		wire.sync.rpc_id(id,{"styles":colors,"radar":radar,"hp":0 if r.mode=="rescue" and g.freeze>0 else g.hp,"online":guests.size(),"players":visible,"ack":g.body.seq,"phase":r.phase,"mode":r.mode,"seconds":ceili(r.ticks/30.),"scores":r.scores,"balls":subset,"lit":r.rescue.lit,"cd":maxi(0,g.cooldown-tick),"count":r.members.size(),"tick":tick,"us":tick_us,"time":int(Time.get_unix_time_from_system())})

func _physics_process(_dt: float) -> void:
	var begin := Time.get_ticks_usec()
	tick += 1
	if tick%120==0: heartbeat()
	for id: int in pending.keys():
		if absi(pending[id])<tick:
			wire.link.disconnect_peer(id)
			pending.erase(id)
	for r: Match in rooms.values():
		simulate(r)
		if tick%2==0 and rooms.has(r.id): broadcast(r)
	tick_us = Time.get_ticks_usec()-begin
