extends Button
## Round holder used wherever a memorised spell appears.
const Kit = preload("res://academy/ui/ui_kit.gd")
const Seal = preload("res://academy/ui/seal.gd")
var seal: Control
var pulse := 0.0:
	set(value):
		pulse = value
		queue_redraw()
var active := false:
	set(value):
		if value and not active and is_inside_tree():
			pulse = 1.0
			create_tween().tween_property(self,"pulse",0.0,0.45).set_ease(Tween.EASE_OUT)
		active = value
		queue_redraw()
var dimmed := false:
	set(value):
		dimmed = value
		queue_redraw()

func _init(diameter := 64.0) -> void:
	custom_minimum_size = Vector2(diameter,diameter)
	focus_mode = Control.FOCUS_NONE
	for state in ["normal","hover","pressed","disabled","focus"]:add_theme_stylebox_override(state,StyleBoxEmpty.new())
	seal = Seal.new(diameter*0.6)
	add_child(seal)
	seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset := diameter*0.2
	seal.offset_left = inset
	seal.offset_top = inset
	seal.offset_right = -inset
	seal.offset_bottom = -inset
	Kit.springy(self)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)

func set_spell(text: String) -> void:
	seal.spell = text
	queue_redraw()

func _draw() -> void:
	var centre := size/2
	var radius := minf(size.x,size.y)/2-3
	var empty: bool = seal.spell.is_empty()
	var lit := active and not dimmed
	if lit:draw_circle(centre,radius+3,Color(Kit.GOLD,0.16))
	draw_circle(centre,radius,Color(Kit.INK,0.5 if empty else 0.86))
	if is_hovered() and not disabled:draw_circle(centre,radius,Color(1,1,1,0.07))
	draw_arc(centre,radius,0,TAU,72,Kit.GOLD if lit else Color(Kit.LINE,0.3 if empty else 0.62),2.2 if lit else 1.2,true)
	if lit:draw_arc(centre,radius-4,0,TAU,72,Color(Kit.GOLD,0.35),1.0,true)
	if pulse > 0:draw_arc(centre,radius+(1.0-pulse)*12,0,TAU,72,Color(Kit.GOLD,pulse*0.8),2.0,true)
	seal.ink = Kit.MUTED if dimmed else Kit.GOLD
	seal.modulate.a = 0.5 if dimmed else 1.0
