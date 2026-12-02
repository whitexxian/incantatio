extends Control
## Shared overlay shell: dimmed room, one hairline surface, title, close, body.
signal closed
const Kit = preload("res://academy/ui/ui_kit.gd")
const RoundButton = preload("res://academy/ui/round_button.gd")
var body: Control
var panel: Panel

func _init(title := "", panel_size := Vector2(1120,632), shade_alpha := 0.62) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.03,0.02,0.06,shade_alpha)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	panel = Panel.new()
	panel.position = ((Vector2(1280,720)-panel_size)/2).round()
	panel.size = panel_size
	panel.add_theme_stylebox_override("panel",Kit.surface(0))
	add_child(panel)
	panel.ready.connect(func():Kit.reveal(panel))
	var heading := Kit.label(title,26,Kit.GOLD,"title")
	heading.position = Vector2(32,20)
	panel.add_child(heading)
	var close := RoundButton.new("close","返回",40)
	close.position = Vector2(panel_size.x-72,16)
	close.pressed.connect(func():closed.emit())
	panel.add_child(close)
	var line := Kit.rule()
	line.position = Vector2(32,68)
	line.size = Vector2(panel_size.x-64,1)
	panel.add_child(line)
	body = Control.new()
	body.position = Vector2(32,84)
	body.size = panel_size-Vector2(64,108)
	panel.add_child(body)
