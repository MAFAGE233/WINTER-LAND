extends SubViewportContainer
const Hero = preload("res://scripts/player/hero.gd")
var model := Hero.new()
var viewport := SubViewport.new()
var angle := -.23
var dragging := false

func _ready() -> void:
	stretch = true
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(viewport)
	viewport.add_child(model)
	var cam := Camera3D.new()
	cam.position = Vector3(0,1.05,4.)
	cam.fov = 31
	viewport.add_child(cam)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("edf6ff")
	env.ambient_light_energy = .39
	cam.environment = env
	for i in 2:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-28,32 if i==0 else -125,0)
		light.light_energy = .75 if i==0 else .9
		light.light_color = Color("fff3dc") if i==0 else Color("8ddfff")
		viewport.add_child(light)
	mouse_default_cursor_shape = CURSOR_DRAG

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	model.rotation.y = lerp_angle(model.rotation.y,angle,clampf(dt*18.,0,1))

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		dragging = e.pressed
	elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and dragging:
		angle += e.relative.x*.016
	accept_event()
