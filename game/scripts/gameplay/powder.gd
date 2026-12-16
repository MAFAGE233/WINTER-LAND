extends MeshInstance3D
const Snow = preload("res://scripts/gameplay/snowfield.gd")
var mat := ShaderMaterial.new()
var ink := Image.create(512,512,false,Image.FORMAT_R8)
var texture := ImageTexture.create_from_image(ink)
var origin := Vector2(-16,-4)
var previous := Vector2.INF
var side := 1.
var dirty := false
var age := 0.
var spray := CPUParticles3D.new()

func _ready() -> void:
	var crystal := SphereMesh.new()
	crystal.radial_segments = 5
	crystal.rings = 2
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("e1f3ff")
	crystal.material = white
	spray.mesh = crystal
	spray.emitting = false
	spray.amount = 36
	spray.lifetime = .38
	spray.direction = Vector3.UP
	spray.gravity = Vector3.DOWN*10.
	spray.spread = 55.
	spray.initial_velocity_min = 1.
	spray.initial_velocity_max = 2.5
	spray.scale_amount_min = .012
	spray.scale_amount_max = .07
	spray.local_coords = false
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)
	mat.shader = preload("res://assets/shaders/powder.gdshader")
	mat.set_shader_parameter("tracks",texture)
	mat.set_shader_parameter("origin",origin)
	mesh = ArrayMesh.new()
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for town in [false,true]:
		build(town)

func build(town: bool) -> void:
	var heights := Snow.grid(town)
	var stride := roundi(sqrt(heights.size()))
	var n := stride/2
	var cell := .25 if town else 2.
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for k in heights.size():
		var x := k%stride-n
		var z := k/stride-n
		points.append(Vector3(x*cell,heights[k],z*cell))
		if abs(x)==n or abs(z)==n: normals.append(Vector3.UP)
		else: normals.append(Vector3(heights[k-1]-heights[k+1],2.*cell,heights[k-stride]-heights[k+stride]).normalized())
		if x==n or z==n or (not town and x>=-13 and x<13 and z>=-13 and z<13): continue
		indices.append_array(PackedInt32Array([k,k+1,k+stride,k+stride,k+1,k+stride+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)

func stamp(p: Vector2,axis: Vector2,tire: bool) -> void:
	var centre := (p-origin)*16.
	for y in range(-5,6):
		for x in range(-5,6):
			var q := Vector2i(centre)+Vector2i(x,y)
			if q.x<1 or q.x>=511 or q.y<1 or q.y>=511: continue
			var d := Vector2(q)-centre
			var across := d.cross(axis)/2.
			var along := d.dot(axis)/(4.6 if tire else 3.4)
			var strength := 1.-smoothstep(.42,1.,along*along+across*across)
			if strength>ink.get_pixelv(q).r: ink.set_pixelv(q,Color(strength,0,0))
	dirty = true

func trail(pos: Vector3,ride: int,grounded: bool,dt: float) -> void:
	var p := Vector2(pos.x,pos.z)
	var delta := p-previous
	var h := Snow.height(pos)
	spray.emitting = grounded and h>.1 and p.distance_squared_to(Vector2(spray.position.x,spray.position.z))>.0005
	spray.position = Vector3(pos.x,h+.025,pos.z)
	if maxf(absf(p.x-origin.x-16.),absf(p.y-origin.y-16.))>10.:
		var next := p.round()-Vector2.ONE*16.
		var old := ink.duplicate()
		ink.fill(Color.BLACK)
		ink.blit_rect(old,Rect2i(0,0,512,512),Vector2i((origin-next)*16.))
		origin = next
		mat.set_shader_parameter("origin",origin)
		dirty = true
	age += dt
	if age>=4.:
		age = 0.
		var faded := ink.duplicate()
		faded.convert(Image.FORMAT_RGBA8)
		faded.blend_rect(fade(),Rect2i(0,0,512,512),Vector2i.ZERO)
		faded.convert(Image.FORMAT_R8)
		ink = faded
		dirty = true
	if not grounded or delta.length()>3.:
		previous = p
	elif delta.length()>=(.22 if ride==1 else .68):
		var axis := delta.normalized()
		var lateral := axis.orthogonal()
		if p.distance_to(Snow.Layout.LAKE)>27.:
			if ride==1:
				for i in ceili(delta.length()/.22):
					for sign_value in [-1.,1.]:
						stamp(p-axis*i*.22+lateral*.89*float(sign_value),axis,true)
			else:
				stamp(p+lateral*side*(.21 if ride==2 else .14),axis,false)
				side *= -1.
		previous = p
	if dirty:
		texture.update(ink)
		dirty = false

func fade() -> Image:
	var layer := Image.create(512,512,false,Image.FORMAT_RGBA8)
	layer.fill(Color(0,0,0,.2))
	return layer
