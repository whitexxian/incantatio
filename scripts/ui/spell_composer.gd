class_name SpellComposer
extends Control
## Bottom panel: type or click words; see every word's grammatical role and the live meaning.

signal spell_changed
signal request_grimoire
signal request_hint
signal request_close
signal slot_saved(index: int)

var selected_slot := 0
var known := {}
var banned: Array = []
var parsed: Dictionary = {}
var line: LineEdit
var strip: TokenStrip
var info: RichTextLabel
var palette: VBoxContainer
var delete_button: Button
var clear_button: Button
var slot_buttons: Array = []
var remember_button: Button
var recall_button: Button
var cost_preview := -1.0
var plan_msg := ""
var mana_ratio := 1.0


const UI = preload("res://scripts/ui/academy_ui.gd")

func _ready() -> void:
	position = Vector2(96,56)
	size = Vector2(1088,608)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shade := ColorRect.new()
	shade.position = -position
	shade.size = Vector2(1280,720)
	shade.color = Color(0.035,0.025,0.05,0.78)
	add_child(shade)
	var bg := Panel.new()
	bg.size = size
	bg.add_theme_stylebox_override("panel",UI.skin("book_frame",20))
	add_child(bg)
	UI.add_icon(self,"quill",Vector2(28,16))
	var heading := Label.new()
	heading.text = "魔咒研究"
	heading.position = Vector2(82,22)
	heading.add_theme_font_override("font",Game.font_title)
	heading.add_theme_font_size_override("font_size",28)
	add_child(heading)
	strip = TokenStrip.new()
	strip.position = Vector2(40,78)
	strip.size = Vector2(624,100)
	strip.composer = self
	add_child(strip)
	line = LineEdit.new()
	line.position = Vector2(40,190)
	line.size = Vector2(456,48)
	line.placeholder_text = "写下咒语…"
	line.caret_blink = true
	line.text_changed.connect(_on_text_changed)
	line.text_submitted.connect(func(_t): _close_input())
	line.gui_input.connect(_on_line_input)
	line.focus_entered.connect(func(): spell_changed.emit())
	line.focus_exited.connect(func(): spell_changed.emit())
	add_child(line)
	delete_button = Button.new()
	delete_button.text = "删除"
	delete_button.tooltip_text = "删除最后一个词"
	delete_button.position = Vector2(504,190)
	delete_button.size = Vector2(76,48)
	delete_button.focus_mode = Control.FOCUS_NONE
	delete_button.pressed.connect(_pop_word)
	add_child(delete_button)
	clear_button = Button.new()
	clear_button.text = "清空"
	clear_button.position = Vector2(588,190)
	clear_button.size = Vector2(76,48)
	clear_button.focus_mode = Control.FOCUS_NONE
	clear_button.pressed.connect(func():set_text(""))
	add_child(clear_button)
	info = RichTextLabel.new()
	info.position = Vector2(42,246)
	info.size = Vector2(620,48)
	info.bbcode_enabled = true
	info.scroll_active = false
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_theme_font_size_override("normal_font_size",18)
	add_child(info)
	var pal_scroll := ScrollContainer.new()
	pal_scroll.position = Vector2(40,300)
	pal_scroll.size = Vector2(656,200)
	pal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pal_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	add_child(pal_scroll)
	palette = VBoxContainer.new()
	palette.custom_minimum_size = Vector2(644,0)
	palette.add_theme_constant_override("separation",8)
	pal_scroll.add_child(palette)
	for i in 4:
		var b := Button.new()
		b.position = Vector2(716,94+i*78)
		b.size = Vector2(328,64)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.toggle_mode = true
		b.add_theme_font_override("font",Game.font_rune)
		b.add_theme_font_size_override("font_size",18)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "记忆槽"
		b.add_theme_stylebox_override("pressed",UI.skin("selected",12))
		var idx := i
		b.gui_input.connect(func(ev): _slot_input(ev,idx))
		b.pressed.connect(func():select_slot(idx))
		add_child(b)
		slot_buttons.append(b)
	recall_button = Button.new()
	recall_button.text = "载入所选咒语"
	recall_button.position = Vector2(40,520)
	recall_button.size = Vector2(224,48)
	recall_button.focus_mode = Control.FOCUS_NONE
	recall_button.pressed.connect(func():load_slot(selected_slot))
	add_child(recall_button)
	remember_button = Button.new()
	remember_button.position = Vector2(280,520)
	remember_button.size = Vector2(384,48)
	remember_button.focus_mode = Control.FOCUS_NONE
	remember_button.tooltip_text = "保存当前咒语，并装备到选中的记忆槽"
	remember_button.pressed.connect(func():save_slot(selected_slot))
	remember_button.add_theme_stylebox_override("normal",UI.skin("selected",12))
	add_child(remember_button)
	var actions := [["魔典","request_grimoire"],["提示","request_hint"],["返回","request_close"]]
	for i in actions.size():
		var button := Button.new()
		button.text = actions[i][0]
		button.position = Vector2(716+i*112,520)
		button.size = Vector2(104,48)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size",16)
		var sig: String = actions[i][1]
		button.pressed.connect(func():emit_signal(sig))
		add_child(button)
	_refresh_slots()


func select_slot(index: int) -> void:
	selected_slot = index
	_refresh_slots()


func _close_input() -> void:
	line.release_focus()
	request_close.emit()


func setup(known_words: Dictionary, banned_words: Array) -> void:
	known = known_words
	banned = banned_words
	for c in palette.get_children():
		palette.remove_child(c)
		c.queue_free()
	for pos in Lex.POS_ORDER:
		var words: Array = []
		for word in Lex.WORDS:
			if Lex.WORDS[word].pos==pos and known.has(word):words.append(word)
		if words.is_empty():continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",8)
		palette.add_child(row)
		var category := Button.new()
		category.text = Lex.POS[pos].zh
		category.custom_minimum_size = Vector2(76,52)
		category.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		category.tooltip_text = "查看"+Lex.POS[pos].zh+"的解释"
		category.focus_mode = Control.FOCUS_NONE
		category.add_theme_font_size_override("font_size",14)
		for state in ["normal","hover","pressed","focus","disabled"]:category.add_theme_stylebox_override(state,UI.skin("panel" if state=="normal" else state,16))
		category.pressed.connect(func():request_grimoire.emit())
		row.add_child(category)
		var flow := HBoxContainer.new()
		flow.custom_minimum_size = Vector2(560,0)
		flow.add_theme_constant_override("separation",6)
		row.add_child(flow)
		for w in Lex.WORDS.keys():
			if Lex.WORDS[w]["pos"] != pos or not known.has(w):
				continue
			var b := Button.new()
			b.text = w
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_override("font", Game.font_rune)
			b.add_theme_font_size_override("font_size", 18)
			for state in ["normal","hover","pressed","focus","disabled"]:
				var skin := UI.skin("panel" if state=="normal" else state,16)
				skin.content_margin_left = 20
				skin.content_margin_right = 20
				b.add_theme_stylebox_override(state,skin)
			var col: Color = Lex.color_of(w)
			b.add_theme_color_override("font_color", col)
			b.add_theme_color_override("font_hover_color", col.lightened(0.3))
			if w in banned:
				b.disabled = true
			b.tooltip_text = "%s · %s【%s】\n%s" % [w, Lex.WORDS[w]["zh"], Lex.POS[pos]["zh"], Lex.WORDS[w]["note"]]
			b.custom_minimum_size = Vector2(64, 52)
			b.pressed.connect(func(): append_word(w))
			flow.add_child(b)
	_on_text_changed(line.text)


func is_typing() -> bool:
	return line.has_focus()


func focus() -> void:
	line.grab_focus()
	line.caret_column = line.text.length()


func set_text(t: String) -> void:
	line.text = t
	line.caret_column = t.length()
	_on_text_changed(t)


func get_text() -> String:
	return line.text.strip_edges()


func append_word(w: String) -> void:
	var t := line.text.strip_edges()
	var toks := SpellParser.tokenize(t)
	# replace a partial last word if it is a prefix of w
	if not toks.is_empty() and not line.text.ends_with(" ") and Lex.pos_of(toks[-1]) == "" and w.begins_with(toks[-1]):
		toks.pop_back()
	toks.append(w)
	set_text(" ".join(toks) + " ")
	Sfx.play("type")


func _pop_word() -> void:
	var toks := SpellParser.tokenize(line.text)
	if not toks.is_empty():
		toks.pop_back()
	set_text(" ".join(toks) + (" " if not toks.is_empty() else ""))


func suggestions() -> Array:
	var t := line.text
	if t.ends_with(" ") or t.strip_edges() == "":
		return []
	var toks := SpellParser.tokenize(t)
	var last: String = toks[-1]
	var out: Array = []
	for w in Lex.WORDS.keys():
		if known.has(w) and w.begins_with(last) and w != last:
			out.append(w)
	return out


func _on_line_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed:
		if Preferences.matches(ev,"autocomplete"):
			var s := suggestions()
			if not s.is_empty():
				append_word(s[0])
			line.accept_event()
		elif Preferences.matches(ev,"menu") or Preferences.matches(ev,"research"):
			_close_input()
			line.accept_event()
		elif Preferences.slot_for(ev,"remember")>=0:
			save_slot(Preferences.slot_for(ev,"remember"))
			line.accept_event()
		elif ev.unicode > 32:
			Sfx.play("type")


func _on_text_changed(t: String) -> void:
	parsed = SpellParser.parse(t, known, banned)
	remember_button.disabled = not parsed["ok"]
	spell_changed.emit()


func set_plan_feedback(cost: float, msg: String, mana: float) -> void:
	cost_preview = cost
	plan_msg = msg
	mana_ratio = mana
	_update_info()


func _update_info() -> void:
	var s := ""
	if parsed.is_empty() or parsed["empty"]:
		s = "[color=#8a8090]魔法语言以动词开头：[/color][color=#f07060]leva[/color] [color=#8a8090]悬浮 ·[/color] [color=#f07060]trahe[/color] [color=#8a8090]牵引 · 光标所指即 [/color][color=#ffd66b]hic[/color]"
	elif not parsed["errors"].is_empty():
		s = "[color=#ff8070]✗ %s[/color]" % parsed["errors"][0]["msg"]
	elif not parsed["ok"]:
		s = "[color=#c8b8a0]… 接下来需要：%s[/color]" % parsed["expect"]
	else:
		var tr := Magic.translate(parsed["ast"])
		s = "[color=#ffe9b0]「%s」[/color]" % tr
		if plan_msg != "":
			s += "   [color=#ff9a80]%s[/color]" % plan_msg
		elif cost_preview >= 0.0:
			var ok := cost_preview <= mana_ratio
			var cost := "%.1f" % cost_preview
			s += "   [color=%s]法力 %s[/color] [color=#8a8090]· 吟唱 %.1f 秒[/color]" % ["#8fd0ff" if ok else "#ff7070", cost, 0.25 + 0.07 * parsed["tokens"].size()]
	info.text = s
	strip.queue_redraw()


func _slot_input(ev: InputEvent, idx: int) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
		save_slot(idx)


func save_slot(i: int) -> void:
	var t := get_text()
	if t == "" or not parsed["ok"]:
		return
	selected_slot = i
	Game.record_spell(t, Magic.translate(parsed["ast"]), false)
	Game.save["slots"][i] = t
	Game.save_game()
	_refresh_slots()
	slot_saved.emit(i)
	Sfx.play("ui")


func load_slot(i: int) -> void:
	var t: String = Game.save["slots"][i]
	if t != "":
		set_text(t)
		Sfx.play("ui")


func _refresh_slots() -> void:
	for i in 4:
		var t: String = Game.save["slots"][i]
		var prefix := ""
		slot_buttons[i].set_pressed_no_signal(i==selected_slot)
		slot_buttons[i].text = "%s%d │ %s" % [prefix, i + 1, t if t != "" else "空槽"]
	recall_button.disabled = Game.save["slots"][selected_slot].is_empty()
	remember_button.text = "记忆并装备到槽 %d" % (selected_slot + 1)


class TokenStrip:
	extends Control
	var composer
	func _draw() -> void:
		var p: Dictionary = composer.parsed
		if p.is_empty():return
		var x := 0.0
		var y := 0.0
		var font_r: Font = Game.font_rune
		var font_u: Font = Game.font_ui
		var err_idx: int = p.errors[0].idx if not p.errors.is_empty() else -1
		for i in p.tokens.size():
			var tk: Dictionary = p.tokens[i]
			var word: String = tk.w
			var color := Lex.color_of(word) if tk.pos!="" else Color("#b6a18d")
			var gloss: String = Lex.WORDS[word].zh if Lex.WORDS.has(word) else "?"
			var sub: String = gloss+(" · "+tk.role if tk.role!="" else "")
			var word_width := font_r.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
			var sub_width := font_u.get_string_size(sub,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
			var width := maxf(word_width,sub_width)+20
			if x+width>size.x:x=0;y+=50
			if y+44>size.y:break
			var rect := Rect2(x,y,width,44)
			draw_texture_rect(preload("res://scripts/ui/academy_ui.gd").atlas("fill_hp" if i==err_idx else "fill_mana"),Rect2(x,y+43,width,2),false)
			draw_string(font_r,rect.position+Vector2((width-word_width)/2,20),word,HORIZONTAL_ALIGNMENT_LEFT,-1,19,color)
			draw_string(font_u,rect.position+Vector2((width-sub_width)/2,38),sub,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#ead5ac"))
			x+=width+6
