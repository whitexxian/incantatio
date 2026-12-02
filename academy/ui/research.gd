extends Control
## Spell research: write, read the sentence back word by word, see what it will do,
## then commit it to one of four memory seals. Parsing and planning stay in the
## original rule scripts; this screen only presents them.
signal spell_changed
signal request_grimoire
signal request_hint
signal request_close
signal slot_saved(index: int)
const Kit = preload("res://academy/ui/ui_kit.gd")
const Seal = preload("res://academy/ui/seal.gd")
const RoundButton = preload("res://academy/ui/round_button.gd")

var selected_slot := 0
var known := {}
var banned: Array = []
var parsed: Dictionary = {}
var line: LineEdit
var tokens: HFlowContainer
var meaning: RichTextLabel
var cost_label: Label
var shelves: VBoxContainer
var slot_cards: Array = []
var slot_seals: Array = []
var slot_phrases: Array = []
var slot_meanings: Array = []
var remember_button: Button
var recall_button: Button
var delete_button: Button
var clear_button: Button
var cost_preview := -1.0
var plan_msg := ""
var mana_now := 100.0
var token_stamp := "\u0001"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.03,0.02,0.06,0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var panel := Panel.new()
	panel.position = Vector2(80,44)
	panel.size = Vector2(1120,632)
	panel.add_theme_stylebox_override("panel",Kit.surface(0))
	add_child(panel)
	var title := Kit.label("魔咒研究",26,Kit.GOLD,"title")
	title.position = Vector2(32,20)
	panel.add_child(title)
	var close := RoundButton.new("close","返回冒险",40)
	close.position = Vector2(1048,16)
	close.pressed.connect(func():request_close.emit())
	panel.add_child(close)
	var top_rule := Kit.rule()
	top_rule.position = Vector2(32,68)
	top_rule.size = Vector2(1056,1)
	panel.add_child(top_rule)
	line = LineEdit.new()
	line.position = Vector2(32,84)
	line.size = Vector2(520,56)
	line.placeholder_text = "写下咒语…"
	line.caret_blink = true
	line.text_changed.connect(_on_text_changed)
	line.text_submitted.connect(func(_text):request_close.emit())
	line.gui_input.connect(_on_line_input)
	panel.add_child(line)
	delete_button = Kit.button("删除",_pop_word,"outline")
	delete_button.tooltip_text = "删除最后一个词"
	clear_button = Kit.button("清空",func():set_text(""),"outline")
	for pair in [[delete_button,568],[clear_button,656]]:
		pair[0].position = Vector2(pair[1],90)
		pair[0].size = Vector2(80,44)
		pair[0].focus_mode = Control.FOCUS_NONE
		panel.add_child(pair[0])
	var token_scroll := ScrollContainer.new()
	token_scroll.position = Vector2(32,236)
	token_scroll.size = Vector2(704,124)
	token_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(token_scroll)
	tokens = HFlowContainer.new()
	tokens.custom_minimum_size.x = 692
	tokens.add_theme_constant_override("h_separation",8)
	tokens.add_theme_constant_override("v_separation",8)
	token_scroll.add_child(tokens)
	var meaning_box := Panel.new()
	meaning_box.name = "Meaning"
	meaning_box.position = Vector2(32,156)
	meaning_box.size = Vector2(704,64)
	meaning_box.add_theme_stylebox_override("panel",Kit.flat(Color(Kit.INK_RAISED,0.9),10))
	panel.add_child(meaning_box)
	meaning = RichTextLabel.new()
	meaning.bbcode_enabled = true
	meaning.scroll_active = false
	meaning.position = Vector2(18,8)
	meaning.size = Vector2(500,48)
	meaning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meaning.add_theme_font_size_override("normal_font_size",17)
	meaning.add_theme_constant_override("line_separation",2)
	meaning_box.add_child(meaning)
	cost_label = Kit.label("",14,Kit.MUTED)
	cost_label.position = Vector2(526,8)
	cost_label.size = Vector2(160,48)
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	meaning_box.add_child(cost_label)
	var shelf_scroll := ScrollContainer.new()
	shelf_scroll.position = Vector2(32,372)
	shelf_scroll.size = Vector2(704,236)
	shelf_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(shelf_scroll)
	shelves = VBoxContainer.new()
	shelves.custom_minimum_size.x = 688
	shelves.add_theme_constant_override("separation",8)
	shelf_scroll.add_child(shelves)
	var divider := ColorRect.new()
	divider.color = Color(Kit.LINE,0.25)
	divider.position = Vector2(752,84)
	divider.size = Vector2(1,524)
	panel.add_child(divider)
	for i in 4:
		var card := Button.new()
		card.position = Vector2(768,84+i*84)
		card.size = Vector2(320,72)
		card.focus_mode = Control.FOCUS_NONE
		card.pressed.connect(func():select_slot(i))
		card.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:save_slot(i))
		panel.add_child(card)
		slot_cards.append(card)
		var seal := Seal.new(48)
		seal.position = Vector2(12,12)
		seal.size = Vector2(48,48)
		card.add_child(seal)
		slot_seals.append(seal)
		var phrase := Kit.label("",17,Kit.TEXT,"rune")
		phrase.position = Vector2(74,11)
		phrase.size = Vector2(234,26)
		phrase.clip_text = true
		phrase.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		card.add_child(phrase)
		slot_phrases.append(phrase)
		var gloss := Kit.label("",13,Kit.MUTED)
		gloss.position = Vector2(74,40)
		gloss.size = Vector2(234,20)
		gloss.clip_text = true
		gloss.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		card.add_child(gloss)
		slot_meanings.append(gloss)
	remember_button = Kit.button("",func():save_slot(selected_slot),"primary")
	remember_button.position = Vector2(768,424)
	remember_button.size = Vector2(320,48)
	remember_button.focus_mode = Control.FOCUS_NONE
	panel.add_child(remember_button)
	recall_button = Kit.button("",func():load_slot(selected_slot),"outline")
	recall_button.position = Vector2(768,480)
	recall_button.size = Vector2(320,44)
	recall_button.focus_mode = Control.FOCUS_NONE
	panel.add_child(recall_button)
	var book := Kit.button("查阅魔典",func():request_grimoire.emit(),"outline")
	var hint := Kit.button("课程提示",func():request_hint.emit(),"outline")
	for pair in [[book,768],[hint,932]]:
		pair[0].position = Vector2(pair[1],568)
		pair[0].size = Vector2(156,40)
		pair[0].focus_mode = Control.FOCUS_NONE
		panel.add_child(pair[0])
	_refresh_slots()
	visibility_changed.connect(func():
		if visible:Kit.reveal(panel))

func setup(known_words: Dictionary, banned_words: Array) -> void:
	known = known_words
	banned = banned_words
	for child in shelves.get_children():
		shelves.remove_child(child)
		child.queue_free()
	for group in Kit.POS_GROUPS:
		var words: Array = []
		for word in Lex.WORDS:
			if Lex.WORDS[word].pos in group[1] and known.has(word):words.append(word)
		if words.is_empty():continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",12)
		shelves.add_child(row)
		var name_ := Kit.label(group[0],14,Kit.MUTED)
		name_.custom_minimum_size = Vector2(44,40)
		name_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(name_)
		var flow := HFlowContainer.new()
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.add_theme_constant_override("h_separation",8)
		flow.add_theme_constant_override("v_separation",8)
		row.add_child(flow)
		for word in words:
			var chip := Button.new()
			chip.text = word
			chip.focus_mode = Control.FOCUS_NONE
			chip.custom_minimum_size = Vector2(0,40)
			chip.disabled = word in banned
			chip.add_theme_font_override("font",Kit.font("rune"))
			chip.add_theme_font_size_override("font_size",18)
			var tint := Kit.word_color(word)
			for state in ["normal","hover","pressed","disabled"]:
				var box := Kit.flat(Kit.INK_HOVER if state in ["hover","pressed"] else Kit.INK_RAISED,8,Color(tint,0.7) if state in ["hover","pressed"] else Color(1,1,1,0.06),1)
				box.content_margin_left = 16
				box.content_margin_right = 16
				chip.add_theme_stylebox_override(state,box)
			for name in ["font_color","font_hover_color","font_pressed_color"]:chip.add_theme_color_override(name,tint)
			var data: Dictionary = Lex.WORDS[word]
			chip.tooltip_text = "%s · %s（%s）\n%s"%[word,data.zh,Lex.POS[data.pos].zh,data.note]+("\n本课禁用" if chip.disabled else "")
			Kit.springy(chip,1.06)
			chip.pressed.connect(func():append_word(word))
			flow.add_child(chip)
	_on_text_changed(line.text)
	_refresh_slots()

func select_slot(index: int) -> void:
	selected_slot = index
	_refresh_slots()

func set_text(text: String) -> void:
	line.text = text
	line.caret_column = text.length()
	_on_text_changed(text)

func get_text() -> String:
	return line.text.strip_edges()

func append_word(word: String) -> void:
	var parts := SpellParser.tokenize(line.text.strip_edges())
	# A half-typed last word is completed, not followed.
	if not parts.is_empty() and not line.text.ends_with(" ") and Lex.pos_of(parts[-1]) == "" and word.begins_with(parts[-1]):parts.pop_back()
	parts.append(word)
	set_text(" ".join(parts)+" ")
	Sfx.play("type")

func _pop_word() -> void:
	var parts := SpellParser.tokenize(line.text)
	if not parts.is_empty():parts.pop_back()
	set_text(" ".join(parts)+(" " if not parts.is_empty() else ""))

func suggestions() -> Array:
	if line.text.ends_with(" ") or line.text.strip_edges().is_empty():return []
	var last: String = SpellParser.tokenize(line.text)[-1]
	var out: Array = []
	for word in Lex.WORDS:
		if known.has(word) and word.begins_with(last) and word != last:out.append(word)
	return out

func _on_line_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:return
	if Preferences.matches(event,"autocomplete"):
		var options := suggestions()
		if not options.is_empty():append_word(options[0])
		line.accept_event()
	elif Preferences.matches(event,"menu") or Preferences.matches(event,"research"):
		request_close.emit()
		line.accept_event()
	elif Preferences.slot_for(event,"remember") >= 0:
		save_slot(Preferences.slot_for(event,"remember"))
		line.accept_event()
	elif event.unicode > 32:Sfx.play("type")

func _on_text_changed(text: String) -> void:
	parsed = SpellParser.parse(text,known,banned)
	spell_changed.emit()
	_refresh()

func set_plan_feedback(cost: float, message: String, mana: float) -> void:
	cost_preview = cost
	plan_msg = message
	mana_now = mana
	_refresh()

func _refresh() -> void:
	if meaning == null or parsed.is_empty():return
	remember_button.disabled = not parsed.ok
	var body := ""
	if parsed.empty:body = "[color=#a79f99]以动词开头，再选择目标。光标所指之处即 [/color][color=#ffd66b]hic[/color][color=#a79f99]。[/color]"
	elif not parsed.errors.is_empty():body = "[color=#e0707a]%s[/color]"%parsed.errors[0].msg
	elif not parsed.ok:body = "[color=#a79f99]接下来需要：%s[/color]"%parsed.expect
	else:
		body = "「%s」"%Magic.translate(parsed.ast)
		if not plan_msg.is_empty():body += "\n[color=#e0707a][font_size=14]%s[/font_size][/color]"%plan_msg
	if meaning.text != body:meaning.text = body
	cost_label.visible = parsed.ok and cost_preview > 0
	if cost_label.visible:
		cost_label.text = "法力 %.1f\n吟唱 %.1f 秒"%[cost_preview,0.25+0.07*parsed.tokens.size()]
		cost_label.add_theme_color_override("font_color",Kit.TEAL if cost_preview <= mana_now else Kit.ROSE)
	var stamp := JSON.stringify(parsed.tokens)+str(parsed.errors)
	if stamp == token_stamp:return
	token_stamp = stamp
	for child in tokens.get_children():
		tokens.remove_child(child)
		child.queue_free()
	var error_index: int = parsed.errors[0].idx if not parsed.errors.is_empty() else -1
	var seek := 0
	for i in parsed.tokens.size():
		var token: Dictionary = parsed.tokens[i]
		var gloss: String = Lex.WORDS.get(token.w,{}).get("zh","？")+(" · "+token.role if not token.role.is_empty() else "")
		var chip := Button.new()
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(maxf(Kit.font("rune").get_string_size(token.w,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x,Kit.font().get_string_size(gloss,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x)+28,56)
		for state in ["normal","hover","pressed"]:
			var box := Kit.flat(Color(Kit.INK_HOVER,0.9) if state != "normal" else Color.TRANSPARENT,8,Kit.ROSE if i == error_index else Color.TRANSPARENT,0)
			box.border_width_bottom = 2
			if i != error_index:box.border_color = Color(Kit.word_color(token.w),0.75)
			chip.add_theme_stylebox_override(state,box)
		chip.tooltip_text = Lex.WORDS.get(token.w,{}).get("note","不认识的词")
		var column := VBoxContainer.new()
		column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation",0)
		chip.add_child(column)
		var word := Kit.label(token.w,20,Kit.word_color(token.w) if not token.pos.is_empty() else Kit.MUTED,"rune")
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(word)
		var role := Kit.label(gloss,13,Kit.MUTED)
		role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(role)
		var start: int = line.text.to_lower().find(token.w,seek)
		var end: int = start+token.w.length()
		seek = end
		chip.pressed.connect(func():
			line.grab_focus()
			line.select(start,end))
		tokens.add_child(chip)

func save_slot(index: int) -> void:
	var text := get_text()
	if text.is_empty() or not parsed.ok:return
	selected_slot = index
	Game.record_spell(text,Magic.translate(parsed.ast),false)
	Game.save.slots[index] = text
	Game.save_game()
	_refresh_slots()
	slot_saved.emit(index)
	Sfx.play("ui")

func load_slot(index: int) -> void:
	var text: String = Game.save.slots[index]
	if text.is_empty():return
	set_text(text)
	line.grab_focus()

func _refresh_slots() -> void:
	if slot_cards.size() != 4:return
	for i in 4:
		var spell: String = Game.save.slots[i]
		var decoded := SpellParser.parse(spell)
		var chosen := i == selected_slot
		for state in ["normal","hover","pressed","focus"]:
			slot_cards[i].add_theme_stylebox_override(state,Kit.flat(Kit.INK_HOVER if state == "hover" or chosen else Kit.INK_RAISED,10,Kit.GOLD if chosen else Color(1,1,1,0.06),1))
		slot_seals[i].spell = spell if decoded.ok else ""
		slot_phrases[i].text = spell if decoded.ok else "空记忆槽"
		slot_phrases[i].add_theme_color_override("font_color",Kit.TEXT if decoded.ok else Kit.FAINT)
		slot_meanings[i].text = Magic.translate(decoded.ast) if decoded.ok else "选中后可把当前咒语记在这里"
		slot_cards[i].tooltip_text = spell+"\n"+slot_meanings[i].text if decoded.ok else ""
	remember_button.text = "记忆到第 %d 枚咒印"%(selected_slot+1)
	recall_button.text = "取出第 %d 枚咒印改写"%(selected_slot+1)
	recall_button.disabled = Game.save.slots[selected_slot].is_empty()
