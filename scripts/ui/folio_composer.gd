extends SpellComposer
## Presentation of the same composer: writing -> meaning -> syntax -> vocabulary.
const FrameSkin=preload("res://scripts/ui/benchmark_skin.gd")
const BindRune=preload("res://scripts/ui/benchmark_bindrune.gd")
var syntax_scroll: ScrollContainer
var syntax_flow: HFlowContainer
var syntax_stamp := ""
var memory_labels: Array=[]
var memory_meanings: Array=[]
var memory_marks: Array=[]
var meaning_frame: Panel
var casting_cost: Label
const INK={"verb":"#7a3438","kind":"#21584e","pron":"#5d412b","mat":"#70431f","qual":"#553a6a"}
func _ready() -> void:
	super._ready()
	theme=Game.theme.duplicate()
	theme.set_stylebox("panel","TooltipPanel",FrameSkin.skin("panel",12))
	theme.set_font_size("font_size","TooltipLabel",16)
	position=Vector2(64,32);size=Vector2(1152,656)
	get_child(0).position=-position
	var cover: Panel=get_child(1)
	cover.size=size;cover.add_theme_stylebox_override("panel",FrameSkin.skin("panel",16))
	var page:=Panel.new();page.name="WritingPage";page.position=Vector2(20,64);page.size=Vector2(752,568);page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_theme_stylebox_override("panel",FrameSkin.skin("paper",16));add_child(page);move_child(page,2)
	for child in get_children():
		if child is Label and child.text=="魔咒研究":child.position=Vector2(84,18)
	line.position=Vector2(44,88)
	line.add_theme_font_size_override("font_size",22)
	line.add_theme_color_override("font_color",Color("#503a42"))
	line.add_theme_color_override("caret_color",Color("#503a42"))
	line.add_theme_color_override("font_placeholder_color",Color("#8b735e"))
	for state in ["normal","read_only","focus"]:
		var field_style:=FrameSkin.skin("paper_focus" if state=="focus" else "paper_field",12)
		field_style.content_margin_top=8;field_style.content_margin_bottom=8
		line.add_theme_stylebox_override(state,field_style)
	line.size=Vector2(516,56)
	delete_button.position=Vector2(568,88)
	clear_button.position=Vector2(656,88)
	paper_button(delete_button);paper_button(clear_button)
	delete_button.size=Vector2(80,56);clear_button.size=Vector2(80,56)
	meaning_frame=Panel.new();meaning_frame.name="SemanticFeedback";meaning_frame.position=Vector2(36,156);meaning_frame.size=Vector2(712,76);meaning_frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	meaning_frame.tooltip_text="研究期间保留上一次指向的世界位置。"
	meaning_frame.add_theme_stylebox_override("panel",FrameSkin.skin("paper_field",12));add_child(meaning_frame);move_child(meaning_frame,get_children().find(info))
	info.position=Vector2(48,168);info.size=Vector2(688,52);info.add_theme_font_size_override("normal_font_size",18)
	info.scroll_active=true;info.mouse_filter=Control.MOUSE_FILTER_STOP
	info.tooltip_text="预览沿用研究前最后指向的位置；返回冒险可重新选择参照。"
	casting_cost=Label.new();casting_cost.position=Vector2(592,168);casting_cost.size=Vector2(144,52);casting_cost.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;casting_cost.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;casting_cost.add_theme_font_size_override("font_size",16);casting_cost.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(casting_cost)
	strip.hide()
	syntax_scroll=ScrollContainer.new();syntax_scroll.position=Vector2(44,244);syntax_scroll.size=Vector2(692,120)
	syntax_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	add_child(syntax_scroll)
	syntax_flow=HFlowContainer.new();syntax_flow.custom_minimum_size.x=676
	syntax_flow.add_theme_constant_override("h_separation",6);syntax_flow.add_theme_constant_override("v_separation",6)
	syntax_scroll.add_child(syntax_flow)
	var vocabulary_scroll: ScrollContainer=palette.get_parent()
	vocabulary_scroll.position=Vector2(44,376);vocabulary_scroll.size=Vector2(692,232)
	for i in 4:
		var button: Button=slot_buttons[i]
		button.position=Vector2(800,88+i*100);button.size=Vector2(304,88)
		for state in ["normal","hover","pressed","focus","disabled"]:button.add_theme_stylebox_override(state,FrameSkin.skin("selected" if state=="pressed" else "panel" if state=="normal" else state,10))
		var marks: Array=[]
		for j in 3:
			var mark:=TextureRect.new();mark.position=Vector2(10,20);mark.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;mark.size=Vector2(48,48);mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
			button.add_child(mark);marks.append(mark)
		memory_marks.append(marks)
		button.name="MemorySlot"+str(i+1)
		var label:=Label.new();label.position=Vector2(72,10);label.size=Vector2(218,48);label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.max_lines_visible=2;label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_override("font",Game.font_rune);label.add_theme_font_size_override("font_size",18)
		button.add_child(label);memory_labels.append(label)
		var gloss:=Label.new();gloss.position=Vector2(72,62);gloss.size=Vector2(218,20);gloss.add_theme_font_size_override("font_size",14);gloss.add_theme_color_override("font_color",Color("#b6c7bd"));gloss.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;gloss.mouse_filter=Control.MOUSE_FILTER_IGNORE
		button.add_child(gloss);memory_meanings.append(gloss)
	remember_button.position=Vector2(800,504);remember_button.size=Vector2(304,52)
	remember_button.icon=UI.icon("quill");remember_button.add_theme_color_override("font_color",Color("#302638"));remember_button.add_theme_color_override("font_hover_color",Color("#302638"));remember_button.add_theme_color_override("font_disabled_color",Color("#665453"))
	for state in ["normal","hover","pressed","focus","disabled"]:remember_button.add_theme_stylebox_override(state,FrameSkin.skin("gold_button" if state=="normal" else "gold_hover" if state in ["hover","focus"] else "gold_"+state,12))
	recall_button.position=Vector2(800,568);recall_button.text="载入";recall_button.tooltip_text="把所选记忆槽载入编辑区"
	quiet_button(recall_button)
	recall_button.size=Vector2(112,48)
	for child in get_children():
		if child is Button and child.text in ["魔典","提示","返回"]:
			child.position=Vector2(920,568) if child.text=="魔典" else Vector2(1032,568) if child.text=="提示" else Vector2(1032,16)
			child.size=Vector2(104,48) if child.text=="魔典" else Vector2(72,48)
			quiet_button(child)
	_refresh_slots()
func quiet_button(button: Button) -> void:
	for state in ["normal","hover","pressed","focus","disabled"]:button.add_theme_stylebox_override(state,FrameSkin.skin("panel" if state=="normal" else state,12))
func paper_button(button: Button) -> void:
	for state in ["normal","hover","pressed","focus","disabled"]:
		var style:=FrameSkin.skin("paper_hover" if state=="hover" else "paper_focus" if state=="focus" else "paper_button",12)
		style.content_margin_left=20;style.content_margin_right=20
		button.add_theme_stylebox_override(state,style)
	button.add_theme_color_override("font_color",Color("#503a42"));button.add_theme_color_override("font_hover_color",Color("#503a42"));button.add_theme_color_override("font_pressed_color",Color("#503a42"));button.add_theme_color_override("font_disabled_color",Color("#8b735e"))
func setup(words: Dictionary,restricted: Array) -> void:
	super.setup(words,restricted)
	for row in palette.get_children():
		for node in row.get_children():
			if node is Button:paper_button(node)
			elif node is HBoxContainer:
				for button in node.get_children():
					paper_button(button)
					var tint:=Color(INK.get(Lex.pos_of(button.text),"#655b5b"))
					button.add_theme_color_override("font_color",tint);button.add_theme_color_override("font_hover_color",tint)
func _update_info() -> void:
	var body: String=""
	if parsed.is_empty() or parsed.empty:body="[color=#756153]以动词开头，再选择目标。光标所指即 hic。[/color]"
	elif not parsed.errors.is_empty():body="[color=#a14b49]"+str(parsed.errors[0].msg)+"[/color]"
	elif not parsed.ok:body="[color=#756153]接下来需要："+str(parsed.expect)+"[/color]"
	else:
		body="[color=#503a42]「"+Magic.translate(parsed.ast)+"」[/color]"
		if not plan_msg.is_empty():body+="\n[color=#a14b49]"+plan_msg+"[/color]"
	if info.text!=body:info.text=body
	if casting_cost!=null:
		casting_cost.visible=parsed.get("ok",false) and cost_preview>=0
		info.size.x=532 if casting_cost.visible else 688
		if casting_cost.visible:
			casting_cost.text="消耗 %.1f 法力\n吟唱 %.1f 秒"%[cost_preview,0.25+0.07*parsed.tokens.size()]
			casting_cost.add_theme_color_override("font_color",Color("#21584e" if cost_preview<=mana_ratio else "#a14b49"))
	if syntax_flow==null:return
	var stamp:=JSON.stringify(parsed)
	if stamp==syntax_stamp:return
	syntax_stamp=stamp
	for child in syntax_flow.get_children():child.queue_free()
	var seek:=0
	for i in parsed.tokens.size():
		var token: Dictionary=parsed.tokens[i]
		var button:=Button.new();button.custom_minimum_size=Vector2(maxf(92,Game.font_rune.get_string_size(token.w,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+32),56);button.focus_mode=Control.FOCUS_NONE
		paper_button(button)
		if not parsed.errors.is_empty() and parsed.errors[0].idx==i:button.add_theme_stylebox_override("normal",FrameSkin.skin("paper_error",12))
		var column:=VBoxContainer.new();column.mouse_filter=Control.MOUSE_FILTER_IGNORE;column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);column.offset_top=4;column.offset_left=8;column.offset_right=-8;column.offset_bottom=-4;column.add_theme_constant_override("separation",0);button.add_child(column)
		var word:=Label.new();word.text=token.w;word.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;word.add_theme_font_override("font",Game.font_rune);word.add_theme_font_size_override("font_size",19);word.add_theme_color_override("font_color",Color(INK.get(token.pos,"#655b5b")));column.add_child(word)
		var role:=Label.new();role.text=Lex.WORDS.get(token.w,{}).get("zh","?")+(" · "+token.role if not token.role.is_empty() else "");role.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;role.add_theme_font_size_override("font_size",14);role.add_theme_color_override("font_color",Color("#503a42"));column.add_child(role)
		button.custom_minimum_size.x=maxf(button.custom_minimum_size.x,Game.font_ui.get_string_size(role.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+24)
		button.tooltip_text=Lex.WORDS.get(token.w,{}).get("note","不认识的词")
		var start: int=line.text.to_lower().find(token.w,seek);var end: int=start+token.w.length();seek=end
		button.pressed.connect(func():line.grab_focus();line.select(start,end))
		syntax_flow.add_child(button)
func _refresh_slots() -> void:
	super._refresh_slots()
	if memory_labels.size()!=4:return
	for i in 4:
		var spell: String=Game.save.slots[i]
		var decoded:=SpellParser.parse(spell)
		var parts:=BindRune.summary(decoded)
		slot_buttons[i].text=""
		memory_labels[i].text=spell if not spell.is_empty() else "空记忆槽"
		memory_meanings[i].text=Magic.translate(decoded.ast) if decoded.ok else ""
		slot_buttons[i].tooltip_text=spell+"\n"+memory_meanings[i].text if decoded.ok else "可保存当前咒语"
		for j in 3:
			memory_marks[i][j].visible=j<parts.size()
			if j<parts.size():memory_marks[i][j].texture=BindRune.texture(parts[j])
