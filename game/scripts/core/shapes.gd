extends RefCounted

var root: Node3D
var batches: Dictionary = {}
var shapes: Dictionary = {}
var dynamic: bool

func _init(parent: Node3D, animate := false) -> void:
	root = parent
	dynamic = animate

func part(kind: String, p: Vector3, size: Vector3, color: String, rot := Vector3.ZERO) -> MeshInstance3D:
	var key := kind + color
	if not shapes.has(key):
		var mesh: PrimitiveMesh
		match kind:
			"box": mesh = BoxMesh.new()
			"ball":
				var b := SphereMesh.new()
				b.radial_segments = 12
				b.rings = 7
				b.height = 1
				b.radius = 0.5
				mesh = b
			_:
				var c := CylinderMesh.new()
				c.radial_segments = 12
				c.rings = 1
				c.height = 1
				c.bottom_radius = 0.5
				c.top_radius = float(kind) * 0.5
				mesh = c
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(color.trim_prefix("+"))
		m.roughness = 0.88
		if color.begins_with("+"):
			m.albedo_color = Color.BLACK
			m.emission_enabled = true
			m.emission = Color(color.trim_prefix("+"))
			m.emission_energy_multiplier = 2.45
		mesh.material = m
		shapes[key] = mesh
		batches[key] = []
	var t := Transform3D(Basis.from_euler(rot).scaled_local(size),p)
	if dynamic:
		var obj := MeshInstance3D.new()
		obj.mesh = shapes[key]
		root.add_child(obj)
		obj.transform = t
		return obj
	batches[key].append(t)
	return null

func flush() -> void:
	for key: String in batches:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = shapes[key]
		mm.instance_count = batches[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batches[key][i])
		var obj := MultiMeshInstance3D.new()
		obj.multimesh = mm
		if "+" in key: obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(obj)
	batches.clear()

