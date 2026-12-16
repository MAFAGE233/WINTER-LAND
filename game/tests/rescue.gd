extends Node
const Api = preload("res://scripts/networking/api.gd")
const Wire = preload("res://scripts/networking/wire.gd")
var wire: Wire
var slot := 0
var seq := 0
var stage := 0
var dir := Vector2.ZERO
var result := false
var assigned := -1
var target := Vector2.ZERO
var achieved := false

func run(w: Wire, api: Api, i: int) -> void:
	wire = w
	slot = i
	get_tree().create_timer(50.).timeout.connect(func() -> void: get_tree().quit(1))
	var id := "Solstice"+str(slot)
	var t := await api.login("","",id,true,"winter_test_device_"+id)
	if t.is_empty():
		get_tree().quit(2)
		return
	wire.snapshot.connect(update)
	wire.join(t)

func update(s: Dictionary) -> void:
	var me: Array = s.players[multiplayer.get_unique_id()]
	if s.phase=="city":
		if result:
			print("PASS rescue ",slot)
			get_tree().quit()
		elif stage==0:
			wire.action("ride","1")
			stage = 1
		elif stage==1 and me[10]==1:
			print("PASS car")
			stage = 2
			await get_tree().create_timer(.6).timeout
			wire.action("ride","2")
		elif stage==2 and me[10]==2:
			print("PASS deer")
			stage = 3
			await get_tree().create_timer(.5).timeout
			wire.action("ride","0")
		elif stage==3 and me[10]==0:
			stage = 4
			wire.action("throw")
			await get_tree().create_timer(.4).timeout
			wire.action("queue","rescue")
		return
	if s.phase=="play" and me[5]==1:
		var pos := Vector2(me[0].x,me[0].z)
		if assigned<0:
			assigned = 1 if pos.y>9 else 2
			target = Vector2(signf(pos.x)*12,12 if assigned==1 else -12)
		var aim := Vector2(-13.55,-12) if assigned==2 and target.x<0 else target
		if assigned==2 and not achieved:
			if absf(pos.x)>13.3: achieved = true
			else: aim = Vector2(signf(target.x)*14,6)
		dir = (aim-pos).limit_length()
		if pos.distance_to(target)<2.78 and s.tick%6==0: wire.action("use")
	if s.phase=="results" and not result:
		print("At ",me[0]," lights ",s.lit," outcome ",s.scores)
		result = s.lit==15 and s.scores[0]==1
		if not result: get_tree().quit(3)
		dir = Vector2.ZERO

func _physics_process(_dt: float) -> void:
	if stage==0: return
	seq += 1
	wire.controls.rpc_id(1,seq,dir,1,0.)


