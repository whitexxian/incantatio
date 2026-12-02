extends Button
## Small circular action button with a line glyph.
const Kit = preload("res://academy/ui/ui_kit.gd")
const Icon = preload("res://academy/ui/icon.gd")
var glyph: Control

func _init(shape := "menu", hint := "", diameter := 44.0) -> void:
	custom_minimum_size = Vector2(diameter,diameter)
	focus_mode = Control.FOCUS_NONE
	tooltip_text = hint
	for state in ["normal","hover","pressed","disabled","focus"]:add_theme_stylebox_override(state,StyleBoxEmpty.new())
	glyph = Icon.new(shape,diameter*0.5)
	add_child(glyph)
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset := diameter*0.25
	glyph.offset_left = inset
	glyph.offset_top = inset
	glyph.offset_right = -inset
	glyph.offset_bottom = -inset
	Kit.springy(self,1.1)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)

func set_shape(shape: String) -> void:
	glyph.shape = shape
	glyph.queue_redraw()

func _draw() -> void:
	var centre := size/2
	var radius := minf(size.x,size.y)/2-2
	var hot := is_hovered()
	draw_circle(centre,radius,Color(Kit.INK_HOVER if hot else Kit.INK,0.9 if hot else 0.72))
	draw_arc(centre,radius,0,TAU,64,Kit.GOLD if hot else Color(Kit.LINE,0.55),1.2,true)
	glyph.tint = Kit.GOLD if hot else Kit.TEXT
