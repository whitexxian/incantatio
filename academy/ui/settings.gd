extends "res://academy/ui/frame.gd"
## Volume and key bindings. Bindings are edited here and nowhere else.
var listening := ""
var binding_buttons := {}
var pages: Array = []
var tabs: Array = []

func _init() -> void:
	super._init("设置",Vector2(820,600))
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation",8)
	body.add_child(bar)
	for i in 2:
		var tab := Button.new()
		tab.text = ["声音","操作"][i]
		tab.custom_minimum_size = Vector2(112,40)
		tab.focus_mode = Control.FOCUS_NONE
		tab.pressed.connect(func():select(i))
		bar.add_child(tab)
		tabs.append(tab)
	var audio := VBoxContainer.new()
	audio.add_theme_constant_override("separation",18)
	for pair in [["Master","总音量"],["Music","背景音乐"],["SFX","音效"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",20)
		audio.add_child(row)
		var name_ := Kit.label(pair[1],16)
		name_.custom_minimum_size = Vector2(140,40)
		name_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(name_)
		var slider := HSlider.new()
		slider.name = pair[0]+"Volume"
		slider.custom_minimum_size = Vector2(460,40)
		slider.max_value = 100
		slider.value = Preferences.volumes[pair[0]]*100
		row.add_child(slider)
		var value := Kit.label("%d"%slider.value,15,Kit.MUTED)
		value.custom_minimum_size = Vector2(48,40)
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)
		var bus: String = pair[0]
		slider.value_changed.connect(func(number):
			Preferences.set_volume(bus,number/100.0)
			value.text = "%d"%number)
	var preview := Kit.button("试听音效",func():pass,"outline")
	preview.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	preview.custom_minimum_size = Vector2(140,44)
	audio.add_child(preview)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",4)
	scroll.add_child(rows)
	for action in Preferences.ACTION_NAMES:
		var row := HBoxContainer.new()
		rows.add_child(row)
		var name_ := Kit.label(Preferences.ACTION_NAMES[action],16)
		name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_.custom_minimum_size.y = 40
		name_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(name_)
		var id: String = action
		var key := Button.new()
		key.custom_minimum_size = Vector2(260,40)
		Kit.style_button(key,"outline")
		key.pressed.connect(func():
			_refresh()
			listening = id
			key.text = "按下新的按键或鼠标键 · Esc 取消")
		row.add_child(key)
		binding_buttons[action] = key
		var gap := Control.new()
		gap.custom_minimum_size.x = 12
		row.add_child(gap)
	for page in [audio,scroll]:
		page.position = Vector2(0,64)
		page.size = Vector2(body.size.x,body.size.y-124)
		body.add_child(page)
		pages.append(page)
	var restore := Kit.button("恢复默认设置",func():
		Preferences.reset_bindings()
		Preferences.volumes = {"Master":0.8,"Music":0.55,"SFX":0.65}
		Preferences.apply_audio()
		Preferences.save_preferences()
		closed.emit())
	restore.position = Vector2(0,body.size.y-44)
	restore.size = Vector2(160,44)
	body.add_child(restore)
	_refresh()
	select(0)

func select(index: int) -> void:
	for i in pages.size():
		pages[i].visible = i == index
		var box := Kit.underline(Kit.GOLD if i == index else Color.TRANSPARENT,2)
		tabs[i].add_theme_stylebox_override("normal",box)
		tabs[i].add_theme_color_override("font_color",Kit.GOLD if i == index else Kit.MUTED)

func _refresh() -> void:
	listening = ""
	for action in binding_buttons:binding_buttons[action].text = Kit.key_text(Preferences.bindings[action])

func _input(event: InputEvent) -> void:
	if listening.is_empty():return
	if not (event is InputEventKey or event is InputEventMouseButton) or not event.pressed:return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.keycode == KEY_ESCAPE:
		_refresh()
		return
	var action := listening
	var error := Preferences.rebind(action,event)
	_refresh()
	if not error.is_empty():binding_buttons[action].text = error
