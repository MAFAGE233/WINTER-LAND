extends RefCounted

# Профиль каждого кольца задают высота, ширина, глубина и смещение вперёд.
var st := SurfaceTool.new()
var parent: Node3D
var mat := StandardMaterial3D.new()

func _init(node: Node3D) -> void:
	parent = node
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .83
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

func finish() -> void:
	st.index()
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = mat
	parent.add_child(mesh)

func vertex(p: Vector3,n: Vector3) -> void:
	st.set_normal(n)
	st.add_vertex(p)

func form(c: String,rows: Array,p := Vector3.ZERO,rot := Vector3.ZERO,n := 16) -> void:
	var basis := Basis.from_euler(rot)
	st.set_color(Color(c))
	var last: Array[Vector3] = []
	for row: Array in rows:
		var ring: Array[Vector3] = []
		var center := p+basis*Vector3(0,row[0],row[3] if row.size()>3 else 0.)
		for j in n:
			var a := TAU*j/n
			ring.append(center+basis*Vector3(sin(a)*row[1]*.5,0,cos(a)*row[2]*.5))
		if not last.is_empty():
			for j in n:
				var k := (j+1)%n
				var side := (ring[k]-ring[j]).cross(ring[j]-last[j]).normalized()
				vertex(last[j],side)
				vertex(ring[j],side)
				vertex(ring[k],side)
				vertex(last[j],side)
				vertex(ring[k],side)
				vertex(last[k],side)
		if last.is_empty() or row==rows[-1]:
			var normal := basis.y*(-1 if last.is_empty() else 1)
			for j in n:
				vertex(center,normal)
				vertex(ring[j],normal)
				vertex(ring[(j+1)%n],normal)
		last = ring

func oval(c: String,p: Vector3,s: Vector3,rot := Vector3.ZERO) -> void:
	var rows := []
	for i in 9:
		var a := lerpf(-1.54,1.54,i/8.)
		rows.append([s.y*sin(a)*.5,s.x*cos(a),s.z*cos(a)])
	form(c,rows,p,rot,12)

func band(c: String,p: Vector3,s: Vector3,rot := Vector3.ZERO) -> void:
	form(c,[[-s.y*.5,s.x,s.z],[s.y*.5,s.x,s.z]],p,rot)

func block(c: String,p: Vector3,s: Vector3,rot := Vector3.ZERO) -> void:
	var b := Basis.from_euler(rot)
	st.set_color(Color(c))
	for a in 3:
		for side in [-1,1]:
			var normal := Vector3.ZERO
			normal[a] = side
			for i in [0,1,2,0,2,3]:
				var q := normal
				q[(a+1)%3] = 1 if i in [1,2] else -1
				q[(a+2)%3] = 1 if i>=2 else -1
				vertex(p+b*(q*s*.5),b*normal)
