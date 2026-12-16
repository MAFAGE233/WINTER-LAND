extends Node3D
const Layout = preload("res://scripts/gameplay/layout.gd")
const Shapes = preload("res://scripts/core/shapes.gd")
const WHITE := "eefaff"
const GOLD := "+ffcd65"
const WOOD := "573247"
const LEAF := "08675e"
const RED := "e73148"
var s := Shapes.new(self)
var rng := RandomNumberGenerator.new()
var snow := preload("res://scripts/gameplay/flurry.gd").new()
const Powder = preload("res://scripts/gameplay/powder.gd")
var powder: Powder
var beacons: Array[MeshInstance3D] = []
var rescue := false
var stands: Array[Node3D] = []
var lights: Array[OmniLight3D] = []
var sky_env := Environment.new()
var sun := DirectionalLight3D.new()
var elapsed := 0.0
var arena := false

func box(p: Vector3, size: Vector3, color: String, angle := 0.0) -> void:
	s.part("box", p,size,color,Vector3(0,0,angle))

func orb(p: Vector3, d: float, color: String) -> void:
	s.part("ball",p,Vector3.ONE*d,color)

func lamp(p: Vector3, radius: float, energy: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color("ffaf58")
	l.omni_range = radius
	l.light_energy = energy
	add_child(l)
	l.position = p
	lights.append(l)

func fir(p: Vector3, height: float, festive := false) -> void:
	var k := height/9.0
	s.part("1",p+Vector3.UP*k,Vector3(.68,2,.68)*k,WOOD)
	for i in 5:
		var w := 6.5-i*1.14
		var b := p + Vector3.UP*(2.45+i*1.28)*k
		s.part("0.12",b,Vector3(w,3,w)*k,LEAF if i%2 else "12515b")
		s.part("0.06",b+Vector3.UP*.43*k,Vector3(w*.86,2.5,w*.86)*k,WHITE)
		if festive:
			var n := 52-i*8
			for j in n:
				var a := TAU*j/n
				var h := .18*sin(5*a)
				var q := b+Vector3(cos(a)*w*(.47-h*.14),-1.21+h,sin(a)*w*(.47-h*.14))
				orb(q,.115,GOLD if j%3 else "+fff4ac")
				if j%3==0:
					orb(q+Vector3.UP*.32,.31,["f52547","ffc441","+ff7056","19c2cb"][j/3%4])
	if festive:
		for i in 5:
			var a := TAU*i/5
			box(p+Vector3(-sin(a)*.28,9.37+cos(a)*.28,0),Vector3(.37,.99,.23),"+ffdf67",a)
		lamp(p+Vector3(0,9.35,.55),3.7,2)
		for i in 15:
			var a := i*TAU/15
			var q := p+Vector3(cos(a)*2.8,.34,sin(a)*2.8)
			box(q,Vector3(.82,.7,.76),[RED,"12b898","8655bd"][i%3])
			box(q,Vector3(.14,.73,.78),"ffc247")
			box(q,Vector3(.84,.72,.13),"ffcf54")

func chalet(p: Vector3, index: int) -> void:
	var wall: String = ["9f443f","227582","bd6740","863755"][index%4]
	var y := 4.1 + (index%3)*.65
	box(p+Vector3.UP*y/2,Vector3(5.6,y,5),wall)
	box(p+Vector3.UP*(y-.15),Vector3(3.84,3.84,4.96),wall,PI/4)
	for side in [-1,1]:
		var a: float = -side*.74
		var q := p+Vector3(side*1.63,y+1.23,0)
		box(q,Vector3(4.65,.42,6.1),WOOD,a)
		box(q+Vector3.UP*.31,Vector3(4.72,.38,6.24),WHITE,a)
		box(p+Vector3(2.72*side,y*.5,2.47),Vector3(.23,y,.32),WOOD)
		for back in [1,-1]:
			for row in (2 if y>4.5 else 1):
				var v := p+Vector3(side*1.63,1.48+row*2.08,back*2.51)
				box(v,Vector3(1.33,1.68,.22),WOOD)
				box(v,Vector3(1.11,1.41,.24),GOLD)
				box(v,Vector3(.09,1.42,.27),WOOD)
				box(v,Vector3(1.12,.1,.27),WOOD)
				box(v-Vector3.UP*.83,Vector3(1.56,.16,.51),WHITE)
			for z in [-1.25,1.25]:
				var v := p+Vector3(side*2.82,1.65,z)
				box(v,Vector3(.13,1.6,1.25),GOLD)
				box(v,Vector3(.15,1.62,.11),WOOD)
				box(v,Vector3(.15,.11,1.28),WOOD)
		for j in 10:
			orb(p+Vector3(side*j*.32,y+2.42-j*.29,3.07),.13,GOLD)
	box(p+Vector3(0,1.16,2.56),Vector3(1.36,2.32,.22),WOOD)
	box(p+Vector3(0,2.52,2.69),Vector3(1.87,.22,.93),WHITE)
	orb(p+Vector3(.45,1.1,2.7),.12,GOLD)
	s.part("1",p+Vector3(0,y+.87,2.55),Vector3(1,.18,1),GOLD,Vector3(PI/2,0,0))
	box(p+Vector3(1.74,y+1.88,-1),Vector3(.85,3,.83),WOOD)
	box(p+Vector3(1.74,y+3.45,-1),Vector3(1,.25,1),WHITE)

func string_lights(a: Vector3,b: Vector3) -> void:
	var last := a
	for i in range(1,33):
		var next := a.lerp(b,i/32.0)-Vector3.UP*sin(i*PI/32)*1.17
		var delta := next-last
		s.part("1",(next+last)/2,Vector3(.028,delta.length(),.028),WOOD,Quaternion(Vector3.UP,delta.normalized()).get_euler())
		orb(next-Vector3.UP*.08,.14,GOLD if i%4 else "+ff755c")
		last = next

func build(battle: bool, dark := false) -> void:
	arena = battle
	rescue = dark
	rng.seed = 108
	var sky := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/night.gdshader")
	sky.sky_material = mat
	sky_env.sky = sky
	sky_env.background_mode = Environment.BG_SKY
	sky_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky_env.ambient_light_color = Color("b0c6ff")
	sky_env.ambient_light_energy = .64
	sky_env.fog_enabled = true
	sky_env.fog_density = .009
	sky_env.fog_light_color = Color("798bc8")
	sky_env.fog_sky_affect = 0
	sky_env.glow_enabled = true
	sky_env.glow_bloom = .07
	sky_env.adjustment_enabled = true
	sky_env.adjustment_saturation = 1.16
	sky_env.adjustment_contrast = 1.045
	var env := WorldEnvironment.new()
	env.environment = sky_env
	add_child(env)
	add_child(sun)
	sun.rotation_degrees = Vector3(-39,-38,0)
	sun.light_color = Color("ffe4dd")
	sun.light_energy = .56
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55
	if not arena:
		powder = preload("res://scripts/gameplay/powder.gd").new()
		add_child(powder)
	else: box(Vector3(0,-.55,0),Vector3(520,1.1,520),"c5defc")
	for i in (130 if arena else 46):
		var angle := rng.randf()*TAU
		var u := Vector3(cos(angle),0,sin(angle))
		if arena: fir(u*rng.randf_range(24,44),rng.randf_range(5,16))
		if i<36:
			s.part("0.04",u*(57 if arena else 278),Vector3(42,rng.randf_range(38,88),42),"96adda")
		if arena: s.part("ball",u*rng.randf_range(21,27),Vector3(6,2,6),WHITE)
	if not arena:
		fir(Vector3.ZERO,9,true)
		for i in Layout.HOUSES.size():
			var v: Vector2 = Layout.HOUSES[i]
			chalet(Vector3(v.x,0,v.y),i)
		for v: Vector2 in Layout.LAMPS:
			var p := Vector3(v.x,0,v.y)
			s.part("1",p+Vector3.UP*2.25,Vector3(.16,4.5,.16),"263451")
			s.part("0.5",p+Vector3.UP*.38,Vector3(.55,.76,.55),"263451")
			s.part("1.45",p+Vector3.UP*4.5,Vector3(.46,.79,.46),"+ffdb86")
			s.part("0",p+Vector3.UP*5.11,Vector3(.97,.53,.97),"263451")
			orb(p+Vector3.UP*5.38,.2,GOLD)
			lamp(p+Vector3.UP*3.88,7,3.8)
			if v.y==9:
				string_lights(p+Vector3.UP*4.86,Vector3(v.x*1.2,4.86,-4))
				string_lights(p+Vector3.UP*4.86,Vector3(v.x*1.2,4.86,17))
			if v.x<0 and v.y!=9:
				string_lights(p+Vector3.UP*4.86,Vector3(-v.x,4.86,v.y))
		for i in 2:
			var mount := preload("res://scripts/gameplay/ride.gd").new()
			add_child(mount)
			mount.model(i+1)
			mount.position = Vector3(Layout.STANDS[i].x,0,Layout.STANDS[i].y)
			mount.rotation.y = .65 if i==0 else -.78
			stands.append(mount)
		for p in Layout.forest():
			fir(Vector3(p.x,preload("res://scripts/gameplay/snowfield.gd").height(Vector3(p.x,0,p.y)),p.y),rng.randf_range(4,14))
		var index := 0
		for p in Layout.cabins():
			chalet(Vector3(p.x,0,p.y),index)
			index += 1
		for p: Vector2 in Layout.CENTRES:
			fir(Vector3(p.x,0,p.y),11)
			string_lights(Vector3(p.x-10,6,p.y-10),Vector3(p.x-10,6,p.y+10))
			string_lights(Vector3(p.x+10,6,p.y-10),Vector3(p.x+10,6,p.y+10))
		s.part("1",Vector3(Layout.LAKE.x,0,Layout.LAKE.y),Vector3(54,.075,54),"81c6ed")
		for i in 44:
			var a := i*TAU/44.
			var p := Vector3(Layout.LAKE.x+cos(a)*27,0,Layout.LAKE.y+sin(a)*27)
			orb(p+Vector3.UP*.35,.27,GOLD)
			s.part("ball",p,Vector3(2,.59,2),WHITE)
		for axis in [-1,1]:
			for i in 43:
				var p := (i-21)*11.
				fir(Vector3(252*axis,0,p),14)
				fir(Vector3(p,0,252*axis),14)
		for d in [-1,1]:
			for i in range(32,242,6):
				box(Vector3(0,.01,i*d),Vector3(6,.03,6),"a1bad8")
				box(Vector3(i*d,.01,0),Vector3(6,.03,6),"a1bad8")
				box(Vector3(0,.03,i*d),Vector3(.16,.04,2),WHITE)
				box(Vector3(i*d,.03,0),Vector3(2,.04,.16),WHITE)
		for i in 12:
			var p := Vector3(-7.3,0,-2.5)
			var a := i*TAU/12
			if i==0:
				s.part("1",p+Vector3.UP*2,Vector3(.37,4,.37),WOOD)
				s.part("1",p+Vector3.UP*4,Vector3(2.51,.39,2.51),WOOD,Vector3(PI/2,0,0))
				s.part("1",p+Vector3(0,4,.18),Vector3(2.13,.14,2.13),"+ffd28a",Vector3(PI/2,0,0))
				box(p+Vector3(.21,4.24,.31),Vector3(.11,.76,.11),WOOD,-.72)
				box(p+Vector3(-.25,4.33,.31),Vector3(.087,.95,.1),WOOD,.65)
			orb(p+Vector3(.93*cos(a),4+.93*sin(a),.28),.112,WOOD)
	else:
		if dark:
			sky_env.fog_density = .064
			sky_env.fog_light_color = Color("1e2947")
			sky_env.ambient_light_color = Color("8494d2")
			sun.light_energy = .12
			for corner: Vector2 in preload("res://scripts/horror/solstice.gd").LIGHTS:
				var pos := Vector3(corner.x,0,corner.y)
				s.part("0.57",pos+Vector3.UP*1.6,Vector3(.65,3.2,.65),WOOD)
				s.part("1",pos+Vector3.UP*3.2,Vector3(1,.15,1),WOOD)
				s.part("0",pos+Vector3.UP*4.63,Vector3(1.47,.76,1.47),WOOD)
				var beacon := Shapes.new(self,true).part("1",pos+Vector3.UP*3.76,Vector3(.92,1,.92),"+77dfff")
				beacons.append(beacon)
		for block: Vector2 in Layout.BLOCKS:
			var p := Vector3(block.x,.78,block.y)
			box(p,Vector3(4,1.56,1.3),"78b9df")
			box(p+Vector3.UP*.8,Vector3(4.15,.22,1.44),WHITE)
		for j in [-1,1]:
			for i in range(-16,17,4):
				box(Vector3(i,.4,17*j),Vector3(4,.8,.7),"84accf")
				box(Vector3(17*j,.4,i),Vector3(.7,.8,4),"84accf")
	for rect: Rect2 in Layout.walls(arena):
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(rect.size.x,1.7 if arena else 6.0,rect.size.y)
		shape.shape = b
		body.add_child(shape)
		add_child(body)
		body.position = Vector3(rect.get_center().x,b.size.y/2,rect.get_center().y)
	s.flush()
	add_child(snow)

func quality(level: int) -> void:
	sun.shadow_enabled = level>=2
	sky_env.glow_enabled = level>=2
	snow.amount = [1150,2100,3600,5200,7200][level]
	get_viewport().scaling_3d_scale = [.6,.75,.9,1.,1.][level]

func light_beacons(lit: int) -> void:
	for i in beacons.size():
		var lamp_mesh := beacons[i]
		var on := (lit & (1<<i))!=0
		if lamp_mesh.has_meta("lit") and lamp_mesh.get_meta("lit")==on: continue
		lamp_mesh.set_meta("lit",on)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("ffd455") if on else Color("49c1ff")
		lamp_mesh.material_override = m
		lamp_mesh.scale.y = 1.7 if on else 1.0
