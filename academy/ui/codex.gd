extends "res://academy/ui/frame.gd"
## The grimoire: vocabulary cards, grammar, the laws of the world and the spell
## journal. Grammar and law texts are the original Grimoire's, unchanged.
const Seal = preload("res://academy/ui/seal.gd")
const TABS := ["词汇","语法","世界规律","咒语手札"]
const WATER := """
[font_size=20][color=#ffd890]水[/color][/font_size]
  水算不上「物」：res 不包括它，leva / trahe / iace 都拿它没办法，也不能把别的东西变成水或凭空造水。
  冻结的水是能行走、能放东西的冰面；它仍然是水。火会把它化开，冰上的东西随即沉下去。
  没结冰的水会把走路的人挡在岸边；掉进水里的火会熄灭，沉底的东西还能再牵回来。
  水从进水口流出，一路流到被冰截断的地方为止。fluens 能让一处死水自己流动，并带动相连的水。

[font_size=20][color=#ffd890]水轮、轮座与吊桥[/color][/font_size]
  水轮（rota）要架在轮座上，身旁有流水，才会转动；它一转，同一间屋里的闸门就开。冻住的水轮不转。
  吊桥由绳子（funis）拽着。绳子断了，桥就落下。
"""
var known := {}
var tab_buttons: Array = []
var pages: Array = []

func _init() -> void:
	super._init("魔典")

func open(known_words: Dictionary) -> void:
	known = known_words
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	tab_buttons.clear()
	pages.clear()
	var nav := VBoxContainer.new()
	nav.size = Vector2(148,400)
	nav.add_theme_constant_override("separation",4)
	body.add_child(nav)
	var divider := ColorRect.new()
	divider.color = Color(Kit.LINE,0.25)
	divider.position = Vector2(164,0)
	divider.size = Vector2(1,body.size.y)
	body.add_child(divider)
	var source := Grimoire.new()
	source.known = known
	var builders := [_vocabulary(),_text(source._grammar()),_text(source._laws()+(WATER if known.has("aqua") else "")),_journal()]
	source.free()
	for i in TABS.size():
		var tab := Button.new()
		tab.text = TABS[i]
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tab.custom_minimum_size = Vector2(148,44)
		tab.pressed.connect(func():select(i))
		nav.add_child(tab)
		tab_buttons.append(tab)
		var page: Control = builders[i]
		page.position = Vector2(188,0)
		page.size = Vector2(body.size.x-188,body.size.y)
		body.add_child(page)
		pages.append(page)
	select(0)
	show()

func select(index: int) -> void:
	for i in pages.size():
		pages[i].visible = i == index
		var chosen := i == index
		var box := Kit.flat(Color(Kit.LINE,0.16) if chosen else Color.TRANSPARENT,8)
		box.border_color = Kit.GOLD
		box.border_width_left = 3 if chosen else 0
		box.content_margin_left = 18
		tab_buttons[i].add_theme_stylebox_override("normal",box)
		tab_buttons[i].add_theme_color_override("font_color",Kit.GOLD if chosen else Kit.TEXT)
	tab_buttons[index].grab_focus()

func _scroll() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	return scroll

func _text(bbcode: String) -> Control:
	var page := RichTextLabel.new()
	page.bbcode_enabled = true
	page.text = bbcode
	page.add_theme_font_size_override("normal_font_size",16)
	page.add_theme_font_override("italics_font",Kit.font("rune"))
	page.add_theme_font_size_override("italics_font_size",18)
	page.add_theme_font_size_override("bold_font_size",16)
	return page

func _vocabulary() -> Control:
	var scroll := _scroll()
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",10)
	scroll.add_child(column)
	for pos in Lex.POS_ORDER:
		var words: Array = Lex.WORDS.keys().filter(func(word):return Lex.WORDS[word].pos == pos)
		if words.is_empty():continue
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation",10)
		column.add_child(head)
		head.add_child(Kit.label(Lex.POS[pos].zh,15,Lex.POS[pos].color))
		var learned: int = words.filter(func(word):return known.has(word)).size()
		head.add_child(Kit.label("%d / %d"%[learned,words.size()],13,Kit.FAINT))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation",12)
		grid.add_theme_constant_override("v_separation",8)
		column.add_child(grid)
		for word in words:
			var card := PanelContainer.new()
			card.custom_minimum_size = Vector2(418,0)
			card.add_theme_stylebox_override("panel",Kit.flat(Color(Kit.INK_RAISED,0.9),8,Color.TRANSPARENT,0,12))
			grid.add_child(card)
			if not known.has(word):
				card.add_child(Kit.label("尚未学习",14,Kit.FAINT))
				continue
			var data: Dictionary = Lex.WORDS[word]
			var lines := VBoxContainer.new()
			lines.add_theme_constant_override("separation",2)
			card.add_child(lines)
			var top := HBoxContainer.new()
			top.add_theme_constant_override("separation",12)
			lines.add_child(top)
			top.add_child(Kit.label(word,20,Lex.color_of(word),"rune"))
			top.add_child(Kit.label(data.zh,16))
			var note := Kit.label(data.note,13,Kit.MUTED)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note.custom_minimum_size.x = 390
			lines.add_child(note)
			if data.has("ex"):
				var sample := RichTextLabel.new()
				sample.bbcode_enabled = true
				sample.fit_content = true
				sample.scroll_active = false
				sample.mouse_filter = Control.MOUSE_FILTER_IGNORE
				sample.add_theme_font_override("italics_font",Kit.font("rune"))
				sample.add_theme_font_size_override("italics_font_size",16)
				sample.text = Grimoire.colorize(data.ex)
				lines.add_child(sample)
		column.add_child(Control.new())
	return scroll

func _journal() -> Control:
	var scroll := _scroll()
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",6)
	scroll.add_child(column)
	var spells: Dictionary = Game.save.spells
	column.add_child(Kit.label("已写下 %d 句不同的咒语。"%spells.size() if not spells.is_empty() else "还没有写下咒语。在魔咒研究中记忆的句子会收在这里。",14,Kit.MUTED))
	var keys := spells.keys()
	keys.sort()
	for key in keys:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",14)
		column.add_child(row)
		var seal := Seal.new(40)
		seal.spell = key
		row.add_child(seal)
		var lines := VBoxContainer.new()
		lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lines.alignment = BoxContainer.ALIGNMENT_CENTER
		lines.add_theme_constant_override("separation",0)
		row.add_child(lines)
		lines.add_child(Kit.label(key,18,Kit.TEXT,"rune"))
		lines.add_child(Kit.label(str(spells[key].zh),13,Kit.MUTED))
		var uses := Kit.label("施放 %d 次"%int(spells[key].n),13,Kit.FAINT)
		uses.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(uses)
	return scroll
