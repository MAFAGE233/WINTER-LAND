extends SceneTree

func _initialize() -> void:
	var model := preload("res://scripts/player/motion.gd").new()
	model.reset(Vector3(0,0,10),false)
	model.input(1,Vector2.UP,3,0.)
	model.step()
	assert(model.p.y>0)
	for i in 120: model.step()
	assert(is_zero_approx(model.p.y) and model.p.z>2.9 and model.p.z<3.4)
	model.reset(Vector3(0,0,10),true)
	model.input(1,Vector2.UP,1,0.)
	for i in 90: model.step()
	assert(model.p.z>6 and model.p.z<6.4)
	print("PASS movement, jump, cover")
	quit()
