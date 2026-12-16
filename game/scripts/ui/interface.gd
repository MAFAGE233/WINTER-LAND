extends CanvasLayer

const GOLD := Color("ffce70")
const ICE := Color("def4ff")
const BLUE := Color("91d8ff")
const DARK := Color("0b1c34")
var base := Control.new()
var pane := VBoxContainer.new()
var shade := TextureRect.new()
var toast := Label.new()
var toast_time := 0.
var bold := FontVariation.new()
var mobile := DisplayServer.is_touchscreen_available()
var english := false

func _ready() -> void:
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = .75
	add_child(base)
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0,.27,.54,.8])
	gradient.colors = PackedColorArray([Color("05132cf0"),Color("081e3ad2"),Color("091e3d15"),Color.TRANSPARENT])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	shade.texture = tex
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.add_child(pane)
	pane.add_theme_constant_override("separation",12)
	pane.custom_minimum_size.x = 354
	base.add_child(toast)
	toast.add_theme_stylebox_override("normal",panel(Color("0b2039ed")))
	toast.add_theme_font_size_override("font_size",19)
	toast.hide()
	base.resized.connect(place)

func place() -> void:
	var margin := 0.
	if mobile:
		var safe := DisplayServer.get_display_safe_area()
		margin = safe.position.x*base.size.x/DisplayServer.screen_get_size().x
	pane.position = Vector2(maxf(margin+28,base.size.x*.075),(base.size.y-pane.size.y)/2)

func clear() -> void:
	for child in pane.get_children():
		pane.remove_child(child)
		child.queue_free()
	pane.size = Vector2(354,0)
	pane.show()
	shade.show()
	pane.modulate.a = .1
	create_tween().tween_property(pane,"modulate:a",1.,.2)

func panel(bg: Color, radius := 15) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(radius)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	st.shadow_color = Color(0,.035,.15,.22)
	st.shadow_size = 8
	st.shadow_offset = Vector2(0,4)
	st.border_color = Color(1,1,1,.18)
	st.set_border_width_all(1)
	return st

func label(parent: Node, title: String, px := 19, color := ICE, strong := false) -> Label:
	var l := Label.new()
	parent.add_child(l)
	l.text = title
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	if strong: l.add_theme_font_override("font",bold)
	return l

func button(parent: Node, title: String, action: Callable, primary := false, height := 55) -> Button:
	var b := Button.new()
	parent.add_child(b)
	b.text = title
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size.y = height
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font",bold)
	b.add_theme_font_size_override("font_size",20 if height>=50 else 17)
	for mode in ["normal","hover","pressed","disabled"]:
		var color := GOLD if primary else Color("153657ed")
		if mode=="hover": color = color.lightened(.13)
		if mode=="pressed": color = color.darkened(.13)
		b.add_theme_stylebox_override(mode,panel(color))
		b.add_theme_color_override("font_color" if mode=="normal" else "font_"+mode+"_color",DARK if primary else ICE)
	if action.is_valid(): b.pressed.connect(action)
	return b

func row(parent: Node) -> HBoxContainer:
	var r := HBoxContainer.new()
	parent.add_child(r)
	r.add_theme_constant_override("separation",10)
	return r

func field(hint: String, secret := false, length := 100) -> LineEdit:
	var f := LineEdit.new()
	pane.add_child(f)
	f.placeholder_text = hint
	f.secret = secret
	f.max_length = length
	f.add_theme_font_size_override("font_size",19)
	f.add_theme_stylebox_override("normal",panel(Color("071930ee")))
	f.add_theme_stylebox_override("focus",panel(Color("19507a")))
	return f

func say(line: String) -> void:
	toast.text = line.left(84)
	toast.reset_size()
	toast.position = Vector2((base.size.x-toast.size.x)*.5,base.size.y-105)
	toast.show()
	toast_time = 3.2

func _process(dt: float) -> void:
	if pane.visible:
		pane.reset_size()
		place()
	toast_time -= dt
	if toast_time<=0: toast.hide()
