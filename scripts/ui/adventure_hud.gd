extends Control
## Corner vitals, four stable memory seals, concise active-spell feedback.
signal slot_selected(index: int)
signal research_requested
signal grimoire_requested
signal menu_requested
signal wand_toggled
const UI = preload("res://scripts/ui/academy_ui.gd")
const Runes = preload("res://scripts/ui/rune_alphabet.gd")
var slot_buttons: Array[Button] = []
var slot_icons: Array[TextureRect] = []
var slot_captions: Array[Label] = []
var feedback: Label
var spell_name: Label
var health: ProgressBar
var mana: ProgressBar
var casting: ProgressBar
var hp_number: Label
var mp_number: Label
var enemy_panel: Panel
var enemy_health: ProgressBar
var enemy_name: Label
var target_info: Label
var target_panel: Panel
var selected_spell := ""
var rune_components: Array = []
var wand_button: Button
var wand_drawn := true
var feedback_panel: Panel
var current_slot := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var vitals := _panel(Vector2(24,8),Vector2(276,96))
	vitals.name = "Vitals"
	var portrait := TextureRect.new()
	var crop := AtlasTexture.new()
	crop.atlas = Wizard.APPRENTICE_SHEET
	crop.region = Rect2(6,1,24,24)
	portrait.texture = crop
	portrait.position = Vector2(12,24)
	portrait.size = Vector2(48,48)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_SCALE
	vitals.add_child(portrait)
	UI.add_icon(vitals,"heart",Vector2(68,14),Vector2(32,32))
	UI.add_icon(vitals,"mana",Vector2(68,50),Vector2(32,32))
	health = _meter(vitals,Vector2(104,26),Vector2(112,10),"hp")
	mana = _meter(vitals,Vector2(104,62),Vector2(112,10),"mana")
	hp_number = _label(vitals,"100",Vector2(222,20),Vector2(38,24),14)
	mp_number = _label(vitals,"100",Vector2(222,56),Vector2(38,24),14)
	var slots := HBoxContainer.new()
	slots.position = Vector2(404,592)
	slots.size = Vector2(472,112)
	slots.add_theme_constant_override("separation",8)
	add_child(slots)
	for i in 4:
		var button := RuneButton.new()
		button.custom_minimum_size = Vector2(112,112)
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		UI.style_button(button)
		button.add_theme_stylebox_override("pressed",UI.skin("selected",8))
		button.pressed.connect(func():slot_selected.emit(i))
		slots.add_child(button)
		slot_buttons.append(button)
		slot_icons.append(UI.add_icon(button,"book",Vector2(40,40)))
		var secondary: Array = []
		for at in [Vector2(40,16),Vector2(80,24),Vector2(80,56),Vector2(64,72),Vector2(40,72),Vector2(16,56),Vector2(16,24),Vector2(64,16)]:
			secondary.append(UI.add_icon(button,"book",at,Vector2(16,24)))
		rune_components.append(secondary)
	wand_button = Button.new()
	wand_button.position = Vector2(340,592)
	wand_button.size = Vector2(52,52)
	wand_button.focus_mode = Control.FOCUS_NONE
	wand_button.icon = UI.icon("wand")
	wand_button.tooltip_text = "收起魔杖 / 空手探索"
	wand_button.pressed.connect(func():wand_toggled.emit())
	add_child(wand_button)
	spell_name = _label(self,"",Vector2(340,684),Vector2(600,24),18)
	spell_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spell_name.add_theme_font_override("font",Game.font_rune)
	spell_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	spell_name.hide()
	feedback_panel = _panel(Vector2(340,548),Vector2(600,44))
	feedback = _label(feedback_panel,"",Vector2(14,10),Vector2(572,24),16)
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	casting = _meter(self,Vector2(536,582),Vector2(208,8),"cast")
	casting.hide()
	var actions := HBoxContainer.new()
	actions.position = Vector2(1076,652)
	actions.add_theme_constant_override("separation",8)
	add_child(actions)
	for action in [["quill","研究",research_requested],["book","魔典",grimoire_requested],["menu","菜单",menu_requested]]:
		var button := Button.new()
		button.custom_minimum_size = Vector2(52,52)
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = action[1]
		UI.style_button(button)
		var sig: Signal = action[2]
		button.pressed.connect(func():sig.emit())
		actions.add_child(button)
		UI.add_icon(button,action[0],Vector2(10,10))
	target_panel = _panel(Vector2(380,504),Vector2(520,44))
	target_panel.hide()
	target_info = _label(target_panel,"",Vector2(14,10),Vector2(492,26),16)
	target_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	enemy_panel = _panel(Vector2(980,20),Vector2(276,76))
	enemy_name = _label(enemy_panel,"",Vector2(16,10),Vector2(244,25),18)
	enemy_health = _meter(enemy_panel,Vector2(16,44),Vector2(244,16),"hp")
	enemy_panel.hide()

func _panel(at: Vector2, dimensions: Vector2) -> Panel:
	var panel := Panel.new()
	panel.position = at
	panel.size = dimensions
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",UI.frame())
	add_child(panel)
	return panel

func _label(parent: Node,text: String,at: Vector2,dimensions: Vector2,font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.size = dimensions
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_shadow_color",Color("#211b2c"))
	label.add_theme_constant_override("shadow_offset_x",2)
	label.add_theme_constant_override("shadow_offset_y",2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _meter(parent: Node,at: Vector2,dimensions: Vector2,kind: String) -> ProgressBar:
	var meter := ProgressBar.new()
	meter.position = at
	meter.size = dimensions
	meter.show_percentage = false
	meter.add_theme_font_size_override("font_size",6)
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_theme_stylebox_override("background",UI.meter())
	meter.add_theme_stylebox_override("fill",UI.meter(kind))
	parent.add_child(meter)
	meter.size = dimensions
	return meter

func show_slots(slots: Array,selected: int) -> void:
	current_slot = selected
	for i in slot_buttons.size():
		var spell: String = slots[i]
		var parsed := SpellParser.parse(spell)
		var description := Magic.translate(parsed.ast) if parsed.ok else "空槽"
		slot_icons[i].texture = Runes.glyph(spell.split(" ")[0]) if parsed.ok else UI.icon("book")
		slot_icons[i].modulate.a = 1.0 if parsed.ok else 0.35
		slot_buttons[i].tooltip_text = "%s\n%s"%[spell,description]
		slot_buttons[i].set_pressed_no_signal(i==selected)
		var words := spell.split(" ",false)
		var secondary: Array = rune_components[i]
		for j in secondary.size():
			secondary[j].visible = parsed.ok and j+1<words.size()
			if secondary[j].visible:
				secondary[j].texture = Runes.glyph(words[j+1])
	selected_spell = slots[selected]
	set_wand(wand_drawn,selected)

func set_wand(drawn: bool,selected: int) -> void:
	wand_drawn = drawn
	wand_button.icon = UI.icon("wand" if drawn else "hand")
	wand_button.tooltip_text = "收起魔杖 / 空手探索" if drawn else "取出魔杖"
	for i in slot_buttons.size():slot_buttons[i].set_pressed_no_signal(drawn and i==selected)

func _short_name(spell: String) -> String:
	var words := spell.split(" ",false)
	var verb: String = Lex.WORDS.get(words[0],{}).get("zh",words[0])
	var subject := "组合"
	for word in words.slice(1):
		if word in ["ad","ab","super","in"]:break
		if Lex.pos_of(word) in ["kind","pron"]:subject = Lex.WORDS[word].zh
	if "omnis" in words:subject = "全"+subject
	return verb+"·"+subject

func show_target(text: String) -> void:
	target_info.text = text
	target_info.tooltip_text = text
	target_panel.visible = not text.is_empty()

func show_enemy(enemy) -> void:
	enemy_panel.visible = enemy!=null
	if enemy!=null:
		enemy_name.text = "%s   %d"%[enemy.display_name,ceili(enemy.hp)]
		enemy_health.max_value = enemy.max_hp
		enemy_health.value = enemy.hp

func show_feedback(player: Wizard,plan: Dictionary,parsed: Dictionary) -> void:
	health.max_value = player.max_hp
	health.value = player.hp
	mana.max_value = player.max_mana
	mana.value = player.mana
	hp_number.text = str(ceili(player.hp))
	mp_number.text = str(floori(player.mana))
	health.tooltip_text = "生命 %.1f / %.0f"%[player.hp,player.max_hp]
	mana.tooltip_text = "法力 %.1f / %.0f"%[player.mana,player.max_mana]
	if parsed.get("ok",false):
		slot_buttons[current_slot].tooltip_text = selected_spell+"\n"+Magic.translate(parsed.ast)
		if not plan.is_empty():slot_buttons[current_slot].tooltip_text += "\n法力消耗 %.1f"%plan.cost
	casting.visible = not player.chant.is_empty()
	var message := ""
	var color := Color("#ead5ac")
	if casting.visible:
		casting.value = 100.0*player.chant.t/player.chant.total
		message = "吟唱中 · "+player.chant.text
		color = Color("#8ad3ce")
	elif parsed.get("empty",true):
		message = ""
	elif not parsed.ok:
		message = parsed.errors[0].msg if not parsed.errors.is_empty() else "咒语尚未写完"
		color = Color("#df8c91")
	elif not plan.is_empty():
		message = Magic.preview_warning(plan)
		if message.is_empty() and player.mana<plan.cost: message = "法力不足 · 需要 %.1f"%plan.cost
		if not message.is_empty():color = Color("#df8c91")
		else:message = "%s · %.1f 法力"%[Magic.translate(parsed.ast),plan.cost]
	if not wand_drawn and not casting.visible:message = ""
	elif not casting.visible and not message.is_empty() and not plan.is_empty() and Magic.preview_warning(plan).is_empty() and player.mana>=plan.cost:message = ""
	feedback.text = message
	feedback_panel.visible = not message.is_empty()
	feedback.add_theme_color_override("font_color",color)

class RuneButton extends Button:
	func _make_custom_tooltip(text: String) -> Object:
		var panel := PanelContainer.new()
		panel.theme = Game.theme
		panel.add_theme_stylebox_override("panel",preload("res://scripts/ui/academy_ui.gd").skin("book_frame",18))
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation",8)
		panel.add_child(column)
		var lines := text.split("\n")
		for i in lines.size():
			var label := Label.new()
			label.text=lines[i]
			label.custom_minimum_size.x=340
			label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			label.add_theme_font_size_override("font_size",20 if i==0 else 16)
			if i==0:label.add_theme_font_override("font",Game.font_rune)
			column.add_child(label)
		return panel
