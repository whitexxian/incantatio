extends "res://academy/ui/frame.gd"
## Course records: finished lessons on the left, the chosen record on the right.
const Icon = preload("res://academy/ui/icon.gd")
const Seal = preload("res://academy/ui/seal.gd")
var detail: VBoxContainer
var course_buttons := {}

func _init(current_course := "") -> void:
	super._init("课程档案",Vector2(960,600))
	var ids: Array = Levels.order().filter(func(id):return id == current_course or Game.is_done(id))
	if ids.is_empty():
		var empty := Kit.label("完成第一课后，课程记录和解法印记会收在这里。",16,Kit.MUTED)
		empty.size = body.size
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		body.add_child(empty)
		return
	var scroll := ScrollContainer.new()
	scroll.size = Vector2(264,body.size.y)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 248
	list.add_theme_constant_override("separation",4)
	scroll.add_child(list)
	for id in ids:
		var item := Button.new()
		item.text = Levels.get_level(id).title
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.custom_minimum_size = Vector2(248,40)
		item.pressed.connect(func():show_course(id))
		list.add_child(item)
		course_buttons[id] = item
	var divider := ColorRect.new()
	divider.color = Color(Kit.LINE,0.25)
	divider.position = Vector2(280,0)
	divider.size = Vector2(1,body.size.y)
	body.add_child(divider)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.position = Vector2(304,0)
	detail_scroll.size = Vector2(body.size.x-304,body.size.y)
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(detail_scroll)
	detail = VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation",8)
	detail_scroll.add_child(detail)
	show_course(current_course if current_course in ids else ids[-1])

func show_course(id: String) -> void:
	for other in course_buttons:
		var chosen: bool = other == id
		var box := Kit.flat(Color(Kit.LINE,0.16) if chosen else Color.TRANSPARENT,8)
		box.border_color = Kit.GOLD
		box.border_width_left = 3 if chosen else 0
		box.content_margin_left = 16
		course_buttons[other].add_theme_stylebox_override("normal",box)
		course_buttons[other].add_theme_color_override("font_color",Kit.GOLD if chosen else Kit.TEXT)
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	var level := Levels.get_level(id)
	detail.add_child(Kit.label(level.title,26,Kit.TEXT,"title"))
	var result := Game.record_for(id)
	var status := "已完成" if Game.is_done(id) else "进行中"
	if not result.is_empty():status += "    用时 %.1f 秒    施法 %d 次    法力 %.1f"%[result.time,result.casts,result.mana]
	elif Game.is_done(id):status += "    保留了旧进度；再次完成后会记录用时"
	detail.add_child(Kit.label(status,14,Kit.TEAL if Game.is_done(id) else Kit.MUTED))
	var seals: Array = level.get("seals",[])
	if not seals.is_empty():
		_heading("解法印记")
		var found := Game.seals_of(id)
		for seal in seals:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation",10)
			detail.add_child(row)
			var earned: bool = seal.check in found
			var mark := Icon.new("diamond",14,Kit.GOLD if earned else Kit.FAINT)
			mark.filled = earned
			mark.custom_minimum_size = Vector2(14,24)
			row.add_child(mark)
			row.add_child(Kit.label(seal.text,16,Kit.TEXT if earned else Kit.MUTED))
	var spells: Array = result.get("spells",[])
	if not spells.is_empty():
		_heading("这次用到的咒语")
		for spell in spells:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation",12)
			detail.add_child(row)
			var glyph := Seal.new(36)
			glyph.spell = spell
			row.add_child(glyph)
			var phrase := Kit.label(spell,18,Kit.TEXT,"rune")
			phrase.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(phrase)

func _heading(text: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	detail.add_child(gap)
	detail.add_child(Kit.label(text,14,Kit.GOLD))
	detail.add_child(Kit.rule(Color(Kit.LINE,0.3)))
