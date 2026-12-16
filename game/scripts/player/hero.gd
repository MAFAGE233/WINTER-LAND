extends Node3D
const Shapes = preload("res://scripts/core/shapes.gd")
const BOOT := "283050"
const RED := "ed383e"
const FUR := "fff3dc"
const PINE := "13848b"
var rig := Node3D.new()
var limbs: Array[Node3D] = []
var ember := Node3D.new()
var transport: Node3D
var mount := 0
var shade := Node3D.new()
var phase := 0.0
var pace := 0.0
var dancing := false
var crouch := false
var moving := false
var airborne := false

func _ready() -> void:
	add_child(rig)
	add_child(shade)
	shade.visible = false
	var ghost := Shapes.new(shade)
	ghost.part("0.32",Vector3(0,1.18,0),Vector3(1.57,2.18,1.39),"201f45")
	ghost.part("ball",Vector3(0,2.16,0),Vector3(1.25,1.44,1.28),"462864")
	ghost.part("ball",Vector3(0,2.13,.28),Vector3(1,1.04,.89),"120f29")
	for side in [-1,1]:
		ghost.part("ball",Vector3(.19*side,2.17,.69),Vector3(.2,.095,.1),"+8affff",Vector3(0,0,.26*side))
		ghost.part("0",Vector3(.51*side,2.78,0),Vector3(.31,1.2,.33),"82b4ff",Vector3(-.22,0,-.45*side))
		ghost.part("ball",Vector3(.57*side,1.32,.19),Vector3(.48,1.06,.57),"312952",Vector3(0,0,.36*side))
	ghost.flush()
	add_child(ember)
	var prop := Shapes.new(ember,true)
	prop.part("box",Vector3(.028,1.601,.235),Vector3(.012,.012,.118),"eee8d1")
	prop.part("ball",Vector3(.028,1.601,.294),Vector3.ONE*.016,"+ff632b")
	ember.add_child(smoke)
	var haze := Shapes.new(smoke,true)
	for j in 5: haze.part("ball",Vector3.ZERO,Vector3.ONE,"cddde6")
	ember.hide()
	dress(Closet.SHOW)

const Closet = preload("res://scripts/player/closet.gd")
const Tailor = preload("res://scripts/player/tailor.gd")
const SKIN := "edb288"
const HAIR := "442535"
const DARK := "182239"
const WHITE := "fff8e9"
var look := {}
var lower: Array[Node3D] = []
var smoking := false
var smoke := Node3D.new()


func outfit(color: String) -> void:
	for id: String in Closet.ITEMS:
		if Closet.paint(id)==color:
			dress(Closet.try_on(look,id))
			return

func dress(data: Dictionary) -> void:
	if look==data and not limbs.is_empty(): return
	look = data.duplicate()
	for obj in rig.get_children():
		rig.remove_child(obj)
		obj.queue_free()
	limbs.clear()
	lower.clear()
	var woman: bool = look.get("body","man")=="woman"
	var top: String = look.get("top","")
	var chest := .43 if woman else .49
	var waist := .31 if woman else .38
	var s := Tailor.new(rig)
	s.form(SKIN,[[.86,.42,.29],[1.09,waist,.23],[1.34,chest,.288],[1.43,chest,.24],[1.49,.18,.17],[1.58,.16,.17]])
	s.form(DARK,[[.79,.415,.28],[.88,.445,.299],[.99,.39,.272]])
	s.band("425076",Vector3(0,.981,0),Vector3(.4,.046,.277))
	if woman and top=="":
		s.form(DARK,[[1.21,.381,.28],[1.32,.455,.31],[1.39,.449,.294]])
		s.band("50638a",Vector3(0,1.22,0),Vector3(.393,.042,.28))
		for sign_x in [-1,1]:
			s.oval(DARK,Vector3(.129*sign_x,1.406,0),Vector3(.066,.153,.276))
	if top!="": jacket(s,top,chest)
	var pants: String = look.get("pants","")
	if pants!="":
		s.form(Closet.paint(pants),[[.79,.448,.305],[.89,.476,.32],[.99,.406,.29]])
		s.band(DARK,Vector3(0,.985,0),Vector3(.417,.048,.3))
		s.block("e9b564",Vector3(0,.984,.15),Vector3(.07,.04,.01))
	head(s,woman)
	extras(s)
	for side in [-1,1]:
		for arm in [false,true]:
			var joint := Node3D.new()
			rig.add_child(joint)
			joint.position = Vector3(side*(chest*.5 if arm else .112),1.39 if arm else .86,0)
			limbs.append(joint)
			var end := Node3D.new()
			end.position.y = -.31 if arm else -.39
			joint.add_child(end)
			lower.append(end)
			if arm: sleeve(joint,end,top,side)
			else: leg(joint,end,pants,side)
	s.finish()

func head(s: Tailor,woman: bool) -> void:
	var hair := "73352e" if woman else HAIR
	s.form(SKIN,[[1.529,.111,.158,.061],[1.565,.239,.237,.04],[1.665,.315,.318,.018],[1.77,.326,.334],[1.863,.289,.28],[1.909,.167,.163]])
	s.oval(hair,Vector3(0,1.791,-.046),Vector3(.363,.351,.333))
	if woman:
		s.oval(hair,Vector3(0,1.60,-.151),Vector3(.385,.69,.22))
		for side in [-1,1]:
			s.oval("9b4935",Vector3(side*.161,1.554,.027),Vector3(.086,.524,.203),Vector3(-.2,0,side*.071))
			s.oval("f8c064",Vector3(.154*side,1.616,.045),Vector3(.038,.062,.047))
	for side in [-1,1]:
		s.oval(SKIN,Vector3(.153*side,1.671,0),Vector3(.058,.096,.063))
		s.oval(hair,Vector3(.145*side,1.77,.038),Vector3(.067,.18,.132))
		var x: float = side*.064
		s.oval(WHITE,Vector3(x,1.697,.165),Vector3(.065,.043,.024))
		s.oval("35202b",Vector3(x,1.696,.177),Vector3(.034,.042,.016))
		s.oval("ffffff",Vector3(x-.006,1.704,.185),Vector3.ONE*.009)
		s.oval(hair,Vector3(x,1.741,.158),Vector3(.081,.015 if woman else .021,.022),Vector3(0,side*.31,side*.08))
		s.oval("de886e",Vector3(x*1.52,1.659,.141),Vector3(.048,.019,.012),Vector3(0,side*.5,0))
	s.oval("e19972",Vector3(0,1.655,.177),Vector3(.04,.044,.038))
	for i in range(-3,4):
		s.oval("ab444d" if woman else "894235",Vector3(i*.011,1.602+i*i*.00094,.172),Vector3(.016,.012,.009))
	for i in 5:
		s.oval(hair if i!=2 else ("91422e" if woman else "522c37"),Vector3(-.108+i*.051,1.836+.042*sin(i*.88),.104),Vector3(.133,.138,.166),Vector3(.1,0,-.52))
	var hat: String = look.get("hat","")
	var dye := Closet.paint(hat)
	if hat in ["santa","beanie"]:
		s.form(dye,[[1.814,.395,.439],[1.958,.383,.392],[2.038,.255,.262],[2.068,.089,.092]])
		s.band(WHITE if hat=="santa" else "196577",Vector3(0,1.846,0),Vector3(.417,.092,.454))
		s.oval(WHITE,Vector3(0,2.088,0),Vector3.ONE*.117)
	elif hat=="cap":
		s.oval(dye,Vector3(0,1.882,0),Vector3(.404,.238,.442))
		s.oval(dye,Vector3(0,1.828,.217),Vector3(.337,.029,.272))
		s.block("ffd46a",Vector3(0,1.884,.221),Vector3(.054,.054,.013),Vector3(0,0,.785))
	elif hat=="crown":
		s.band(dye,Vector3(0,1.906,0),Vector3(.403,.1,.444))
		for i in 8:
			var a := PI*i*.25
			s.form(dye,[[0,.121,.121],[.144,.008,.008]],Vector3(.17*sin(a),1.938,.192*cos(a)))
			s.oval("f0556c",Vector3(.2*sin(a),1.912,.22*cos(a)),Vector3.ONE*.037)

func jacket(s: Tailor,id: String,chest: float) -> void:
	var dye := Closet.paint(id)
	var hem := .77 if id=="parka" else .933
	s.form(dye,[[hem,.49,.35],[1.,.453,.332],[1.35,chest+.097,.394],[1.43,chest+.064,.323],[1.486,.258,.224]])
	s.band(DARK,Vector3(0,hem,0),Vector3(.503,.058,.363))
	s.band(WHITE,Vector3(0,hem+.016,0),Vector3(.51,.012,.372))
	if id in ["hood","parka"]:
		s.oval(dye,Vector3(0,1.36,-.18),Vector3(.463,.366,.25))
		s.band(WHITE if id=="parka" else dye,Vector3(0,1.481,0),Vector3(.37,.105,.35))
	if id=="hood":
		s.oval(dye,Vector3(0,1.086,.164),Vector3(.32,.17,.076))
		for i in [-1,1]: s.block(WHITE,Vector3(i*.06,1.36,.196),Vector3(.011,.194,.012))
	else:
		s.block(DARK,Vector3(0,(hem+1.436)/2,.184),Vector3(.026,1.436-hem,.038))
		for i in 5: s.oval("febc55",Vector3(0,1.342-.081*i,.207),Vector3.ONE*.023)
		for sign_x in [-1,1]:
			s.block(DARK,Vector3(.151*sign_x,1.083,.135),Vector3(.026,.123,.032),Vector3(0,sign_x*.55,sign_x*.45))
		s.oval(WHITE,Vector3(.119,1.306,.178),Vector3(.093,.093,.017),Vector3(0,.35,0))
		s.block("ed484b",Vector3(.12,1.306,.19),Vector3(.05,.05,.01),Vector3(0,.35,.785))
	if id=="alps":
		s.band("295b89",Vector3(0,1.209,0),Vector3(.549,.1,.39))

func sleeve(joint: Node3D,end: Node3D,top: String,side: int) -> void:
	var s := Tailor.new(joint)
	var dye := WHITE if top=="varsity" else Closet.paint(top,SKIN)
	var w := .178 if top!="" else .134
	s.oval(dye,Vector3(0,-.019,0),Vector3(w*1.1,w*1.17,w*1.14))
	s.form(dye,[[-.326,w*.83,w*.86],[-.126,w,w],[0,w,w]])
	s.finish()
	s = Tailor.new(end)
	s.oval(dye,Vector3.ZERO,Vector3.ONE*w*.89)
	s.form(dye,[[-.257,w*.69,w*.7],[-.085,w*.89,w*.94],[0,w*.85,w*.86]])
	if top!="":
		s.band(DARK,Vector3(0,-.25,0),Vector3(w*.81,.067,w*.85))
		s.band(WHITE,Vector3(0,-.241,0),Vector3(w*.83,.018,w*.87))
	s.oval(SKIN,Vector3(0,-.326,.014),Vector3(.106,.164,.114))
	s.oval(SKIN,Vector3(-side*.045,-.311,.049),Vector3(.053,.081,.057))
	if side==1 and look.get("cast","")!="":
		var tint := Closet.paint(look.cast)
		s.oval(tint,Vector3(0,-.419,0),Vector3(.183,.22,.186))
		s.band(WHITE,Vector3(0,-.445,0),Vector3(.203,.032,.201))
		s.oval("edffff",Vector3(0,-.542,0),Vector3.ONE*.151)
		for i in 6:
			var a := TAU*i/6
			s.oval(tint,Vector3(.115*cos(a),-.53,.115*sin(a)),Vector3.ONE*.043)
	s.finish()

func leg(joint: Node3D,end: Node3D,id: String,side: int) -> void:
	var s := Tailor.new(joint)
	var dye := Closet.paint(id,SKIN)
	s.form(dye,[[-.394,.159,.165],[-.141,.208,.236],[0,.211,.242]])
	if id=="":
		s.band(DARK,Vector3(0,-.071,0),Vector3(.22,.157,.261))
		s.band("627fa1",Vector3(0,-.147,0),Vector3(.221,.015,.263))
	if id=="cargo": s.block("314236",Vector3(side*.1,-.216,0),Vector3(.05,.148,.137))
	if id in ["jog","ice"]: s.block("51d6da",Vector3(side*.096,-.205,0),Vector3(.016,.347,.037))
	s.finish()
	s = Tailor.new(end)
	s.oval(dye,Vector3.ZERO,Vector3(.16,.174,.165))
	s.form(dye,[[-.399,.113,.124],[-.143,.164,.168],[0,.153,.164]])
	var boot: String = look.get("boots","")
	if boot=="":
		s.oval(SKIN,Vector3(0,-.416,.041),Vector3(.138,.107,.253))
	else:
		dye = Closet.paint(boot)
		s.band(dye,Vector3(0,-.345,0),Vector3(.177,.199 if boot=="storm" else .132,.189))
		s.oval(dye,Vector3(0,-.393,.048),Vector3(.184,.143,.304))
		s.band(DARK,Vector3(0,-.442,.052),Vector3(.188,.054,.311))
		s.band(WHITE,Vector3(0,-.422,.052),Vector3(.19,.019,.311))
		for i in 3: s.block(DARK if boot=="sneak" else WHITE,Vector3(0,-.315-i*.014,.082+i*.023),Vector3(.108,.013,.013))
	s.finish()

func extras(s: Tailor) -> void:
	var id: String = look.get("extra","")
	var dye := Closet.paint(id)
	match id:
		"scarf":
			s.band(dye,Vector3(0,1.483,0),Vector3(.466,.132,.404))
			s.block(dye,Vector3(-.125,1.306,.186),Vector3(.131,.339,.067),Vector3(-.07,0,-.18))
			s.block(WHITE,Vector3(-.15,1.17,.23),Vector3(.13,.027,.01),Vector3(0,0,-.18))
		"pack":
			s.block(dye,Vector3(0,1.222,-.229),Vector3(.408,.482,.207))
			s.block("8e452b",Vector3(0,1.149,-.348),Vector3(.343,.194,.058))
			s.block("ffce63",Vector3(0,1.228,-.384),Vector3(.083,.047,.03))
			for i in [-1,1]: s.oval(dye,Vector3(i*.164,1.263,0),Vector3(.075,.487,.397))
		"shades":
			for i in [-1,1]:
				s.oval(dye,Vector3(.073*i,1.701,.176),Vector3(.143,.087,.042))
				s.block("8bd8f6",Vector3(i*.073,1.708,.199),Vector3(.032,.009,.006),Vector3(0,0,.67))
			s.block(dye,Vector3(0,1.71,.178),Vector3(.081,.022,.018))
		"phones":
			for i in [-1,1]:
				s.oval(dye,Vector3(i*.185,1.679,0),Vector3(.097,.168,.156))
				s.block(dye,Vector3(i*.189,1.81,0),Vector3(.028,.261,.046))
			s.block(dye,Vector3(0,1.948,0),Vector3(.387,.033,.049))

func mounted(kind: int, speed: float, spirit := false) -> void:
	rig.visible = not spirit
	shade.visible = spirit
	if kind!=mount:
		if transport: transport.queue_free()
		transport = null
		mount = kind
		if mount!=0:
			transport = preload("res://scripts/gameplay/ride.gd").new()
			add_child(transport)
			transport.model(mount)
	if transport: transport.speed = speed

func _process(dt: float) -> void:
	phase += dt
	pace = move_toward(pace,1. if moving else 0.,dt*6)
	var wave := sin(phase*10.)
	shade.position.y = .1+.1*sin(phase*3.)
	rig.position.y = [0.,.42,.97][mount]+.016*sin(phase*2)+pace*.06*abs(wave)
	rig.scale.y = lerpf(rig.scale.y,.73 if crouch else 1.,minf(dt*12,1))
	rig.rotation.z = .18*sin(phase*7) if dancing else .024*sin(phase*2)
	for j in 4:
		var sign_x := -1 if j<2 else 1
		var arm := j%2==1
		var a := wave*pace*sign_x*(.61 if arm else -.68)
		if airborne: a = -.63 if arm else .35*sign_x
		if mount: a = -1.12 if arm else -.83
		lower[j].rotation.x = -.16 if arm else maxf(0.,-a)*.68
		if mount and not arm: lower[j].rotation.x = .99
		if arm and j==3 and look.has("cast") and mount==0:
			a = -.58
			lower[j].rotation.x = -1.
		limbs[j].rotation.x = a
		if arm:
			limbs[j].rotation.z = sign_x*(1.9+.67*wave if dancing else .143+.028*sin(phase*3))
	ember.visible = smoking and mount==0 and not crouch and not dancing and rig.visible
	if ember.visible:
		ember.position = rig.position
		limbs[1].rotation = Vector3(-1.3,0,.4)
		lower[1].rotation.x = -1.86
		for i in 5:
			var puff: Node3D = smoke.get_child(i)
			var k := fmod(phase*.66+i*.2,1.)
			puff.position = Vector3(.028+.08*k*sin(phase*3+k*4),1.605+.38*k,.29+.078*k)
			puff.scale = Vector3.ONE*(.01+.029*sin(k*PI))
