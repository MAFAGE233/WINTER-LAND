extends MultiMeshInstance3D

var emitting := true:
	set(value):
		emitting = value
		visible = value
var amount := 4200:
	set(value):
		amount = value
		if multimesh: multimesh.visible_instance_count = amount

func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/flurry.gdshader")
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = QuadMesh.new()
	batch.instance_count = 7200
	var rng := RandomNumberGenerator.new()
	rng.seed = 932
	for i in batch.instance_count:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
		batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	batch.visible_instance_count = amount
	batch.custom_aabb = AABB(Vector3(-300,-100,-300),Vector3(600,200,600))
	multimesh = batch
