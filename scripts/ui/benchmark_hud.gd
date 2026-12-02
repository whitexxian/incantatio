extends "res://scripts/ui/adventure_hud.gd"
## Candidate only: inherited signals, equip/holster, tooltips and resource updates remain intact.
const FrameSkin=preload("res://scripts/ui/benchmark_skin.gd")
const BindRune=preload("res://scripts/ui/benchmark_bindrune.gd")
var bound_marks: Array=[]
func _ready() -> void:
	super._ready()
	var vitals: Panel=get_node("Vitals")
	vitals.position=Vector2(16,16);vitals.size=Vector2(220,80)
	# The world character supplies identity. Do not repeat a competing portrait in the corner.
	vitals.get_child(0).hide()
	vitals.get_child(1).position=Vector2(12,6)
	vitals.get_child(2).position=Vector2(12,38)
	health.position=Vector2(48,18);mana.position=Vector2(48,50)
	hp_number.position=Vector2(164,12);mp_number.position=Vector2(164,44)
	var old_slots:=slot_buttons[0].get_parent()
	for i in 4:
		var button: Button=slot_buttons[i]
		button.reparent(self)
		button.position=Vector2(1192,284+i*80)
		button.custom_minimum_size=Vector2(72,72);button.size=Vector2(72,72)
		for state in ["normal","hover","pressed","focus","disabled"]:
			button.add_theme_stylebox_override(state,FrameSkin.skin("selected" if state=="pressed" else "panel" if state=="normal" else state,8))
		slot_icons[i].position=Vector2(20,20)
		var positions: Array=[Vector2(6,6),Vector2(48,6),Vector2(48,32),Vector2(48,44),Vector2(28,44),Vector2(6,32),Vector2(6,18),Vector2(28,6)]
		for j in rune_components[i].size():rune_components[i][j].position=positions[j]
		var marks: Array=[]
		for part in 3:
			var mark:=TextureRect.new();mark.position=Vector2(12,12);mark.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;mark.size=Vector2(48,48);mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
			button.add_child(mark);marks.append(mark)
		bound_marks.append(marks)
	old_slots.queue_free()
	wand_button.position=Vector2(1192,224);wand_button.size=Vector2(72,48)
	for state in ["normal","hover","pressed","focus","disabled"]:wand_button.add_theme_stylebox_override(state,FrameSkin.skin("panel" if state=="normal" else state,8))
	casting.position=Vector2(64,104);casting.size=Vector2(156,8)
	feedback_panel.position=Vector2(380,16);feedback_panel.size=Vector2(500,44)
	feedback.size=Vector2(472,24)
	target_panel.position=Vector2(400,652);target_panel.size=Vector2(440,44)
	target_info.size=Vector2(412,26)
	for child in get_children():
		if child is HBoxContainer:
			for button in child.get_children():
				if button is Button:
					for state in ["normal","hover","pressed","focus","disabled"]:button.add_theme_stylebox_override(state,FrameSkin.skin("panel" if state=="normal" else state,8))
func _panel(at: Vector2,dimensions: Vector2) -> Panel:
	var panel:=super._panel(at,dimensions)
	panel.add_theme_stylebox_override("panel",FrameSkin.skin())
	return panel
func show_slots(slots: Array,selected: int) -> void:
	super.show_slots(slots,selected)
	for i in slot_buttons.size():
		var parts:=BindRune.summary(SpellParser.parse(slots[i]))
		slot_icons[i].visible=parts.is_empty()
		for old_mark in rune_components[i]:old_mark.hide()
		for j in 3:
			bound_marks[i][j].visible=j<parts.size()
			if j<parts.size():bound_marks[i][j].texture=BindRune.texture(parts[j])
func show_feedback(player: Wizard,plan: Dictionary,parsed: Dictionary) -> void:
	super.show_feedback(player,plan,parsed)
	# The actor already has an attached chant plaque. Retain only the compact progress meter.
	if not player.chant.is_empty():feedback_panel.hide()

