extends Control
signal action(op: String)
var finger := -1
var look_id := -1
var move := Vector2.ZERO
var yaw := 0.
var invert_y := false
var pitch := -.21
var sensitivity := .004
var run := false
var squat := false
var jump := false
var dance := false
var touch := false
var center := Vector2.ZERO
var active := false
var pressed := false

var radius := 86.

func look(d: Vector2) -> void:
	yaw -= d.x*sensitivity
	pitch = clampf(pitch-d.y*sensitivity*(-1. if invert_y else 1.),-1.12,.62)

func _unhandled_input(e: InputEvent) -> void:
	if not active: return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE: jump = true
			KEY_B: dance = not dance
			KEY_E: action.emit("use")
			KEY_V: action.emit("pov")
			KEY_F: action.emit("throw")
			KEY_T: action.emit("chat")
			KEY_ESCAPE: action.emit("menu")
			KEY_TAB: action.emit("players")
			KEY_I: action.emit("store")
			KEY_M: action.emit("map")
			KEY_F3: action.emit("debug")
	if e is InputEventMouseButton and not touch:
		if e.button_index==MOUSE_BUTTON_RIGHT and (pressed or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED):
			pressed = e.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if pressed else Input.MOUSE_MODE_VISIBLE
		if e.button_index==MOUSE_BUTTON_LEFT and e.pressed: action.emit("throw")
	if e is InputEventMouseMotion and (pressed or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED): look(e.relative)
	if e is InputEventScreenTouch:
		if e.pressed and e.position.distance_to(center)<radius+6.: finger = e.index
		elif e.pressed: look_id = e.index
		elif e.index==finger:
			finger = -1
			move = Vector2.ZERO
			queue_redraw()
		elif e.index==look_id: look_id = -1
	if e is InputEventScreenDrag:
		if e.index==finger:
			move = ((e.position-center)/(radius*.84)).limit_length()
			queue_redraw()
		if e.index==look_id: look(e.relative)

func direction() -> Vector2:
	if not active: return Vector2.ZERO
	var axis := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	if axis.length_squared()>0 or move.length_squared()>0: dance = false
	return (axis+move).limit_length().rotated(-yaw)

func keys() -> int:
	if not active: return 0
	var mask := int(run or Input.is_key_pressed(KEY_SHIFT))+int(jump)*2+int(squat or Input.is_key_pressed(KEY_CTRL))*4+int(dance)*8
	jump = false
	return mask
