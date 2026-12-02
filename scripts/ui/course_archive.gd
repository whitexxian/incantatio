extends Control

signal closed

var current_course := ""
var picker: OptionButton
var entry: RichTextLabel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.04, 0.08, 0.73)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(800, 540)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	var header := Label.new()
	header.text = "课程档案"
	header.add_theme_font_override("font", Game.font_title)
	header.add_theme_font_size_override("font_size", 32)
	header.add_theme_color_override("font_color", Game.GOLD.lightened(0.2))
	column.add_child(header)
	picker = OptionButton.new()
	picker.item_selected.connect(_show_entry)
	column.add_child(picker)
	entry = RichTextLabel.new()
	entry.bbcode_enabled = true
	entry.size_flags_vertical = Control.SIZE_EXPAND_FILL
	entry.add_theme_font_override("italics_font", Game.font_rune)
	column.add_child(entry)
	var back := Button.new()
	back.text = "关闭"
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.custom_minimum_size = Vector2(105, 36)
	back.pressed.connect(func(): closed.emit())
	column.add_child(back)
	back.grab_focus()
	var selected := 0
	for id in Levels.order():
		if id != current_course and not Game.is_done(id):
			continue
		picker.add_item(Levels.get_level(id)["title"])
		var index := picker.item_count - 1
		picker.set_item_metadata(index, id)
		if id == current_course:
			selected = index
	if picker.item_count == 0:
		picker.hide()
		entry.text = "完成第一课后，课程记录和解法印记会收入这里。"
	else:
		picker.select(selected)
		_show_entry(selected)


func _unhandled_key_input(event: InputEvent) -> void:
	if Preferences.matches(event,"menu"):
		get_viewport().set_input_as_handled()
		closed.emit()


func _show_entry(index: int) -> void:
	var id: String = picker.get_item_metadata(index)
	var progress := "已完成" if Game.is_done(id) else "进行中"
	var result := Game.record_for(id)
	var heading := "[color=#d9ad76]%s[/color]\n" % progress
	if not result.is_empty():
		heading += "最近一次  ·  %.1f 秒  ·  %d 次施法  ·  %.1f 法力\n" % [result["time"], result["casts"], result["mana"]]
	elif Game.is_done(id):
		heading += "保留了旧进度与印记。再次完成后将记录用时。\n"
	var details := "\n[color=#eed3a4]解法印记[/color]\n"
	var found := Game.seals_of(id)
	for seal in Levels.get_level(id).get("seals", []):
		var mark := "[color=#edc78d]✦[/color]" if seal["check"] in found else "[color=#908496]◇[/color]"
		details += "%s  %s\n" % [mark, seal["text"]]
	var spells: Array = result.get("spells", [])
	if not spells.is_empty():
		details += "\n[color=#eed3a4]最近使用的咒语[/color]\n"
		for spell in spells:
			details += Grimoire.colorize(spell) + "\n"
	entry.text = heading + details
