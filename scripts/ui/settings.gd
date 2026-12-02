extends Control
signal closed
const UI = preload("res://scripts/ui/academy_ui.gd")
var listening := ""
var binding_buttons := {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 200
	size = Vector2(1280,720)
	theme = Game.theme
	var shade := ColorRect.new()
	shade.color = Color(0.03,0.02,0.05,0.86)
	shade.size = size
	add_child(shade)
	var panel := PanelContainer.new()
	panel.position = Vector2(180,48)
	panel.size = Vector2(920,624)
	panel.add_theme_stylebox_override("panel",UI.skin("book_frame",24))
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	panel.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "设置"
	title.add_theme_font_override("font",Game.font_title)
	title.add_theme_font_size_override("font_size",32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := Button.new()
	close.text = "返回"
	close.custom_minimum_size = Vector2(120,48)
	close.pressed.connect(func():closed.emit())
	header.add_child(close)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(tabs)
	var audio := VBoxContainer.new()
	audio.name = "声音"
	audio.add_theme_constant_override("separation",24)
	tabs.add_child(audio)
	for pair in [["Master","总音量"],["Music","背景音乐"],["SFX","音效"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",20)
		audio.add_child(row)
		var label := Label.new()
		label.text = pair[1]
		label.custom_minimum_size = Vector2(156,48)
		row.add_child(label)
		var slider := HSlider.new()
		slider.name = pair[0]+"Volume"
		slider.custom_minimum_size = Vector2(440,48)
		slider.max_value = 100
		slider.step = 1
		slider.value = Preferences.volumes[pair[0]]*100
		slider.add_theme_stylebox_override("slider",StyleBoxEmpty.new())
		slider.add_theme_stylebox_override("grabber_area",StyleBoxEmpty.new())
		slider.add_theme_stylebox_override("grabber_area_highlight",StyleBoxEmpty.new())
		slider.add_theme_icon_override("grabber",UI.icon("mana"))
		slider.add_theme_icon_override("grabber_highlight",UI.icon("mana"))
		var track_holder := Control.new()
		track_holder.custom_minimum_size = Vector2(440,48)
		row.add_child(track_holder)
		var track := ProgressBar.new()
		track.position = Vector2(0,19)
		track.show_percentage = false
		track.add_theme_font_size_override("font_size",6)
		track.add_theme_stylebox_override("background",UI.meter())
		track.add_theme_stylebox_override("fill",UI.meter("mana"))
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.value = slider.value
		track_holder.add_child(track)
		track.size = Vector2(440,10)
		track_holder.add_child(slider)
		slider.size = Vector2(440,48)
		var value := Label.new()
		value.text = str(int(slider.value))+"%"
		value.custom_minimum_size.x = 64
		row.add_child(value)
		var bus: String = pair[0]
		slider.value_changed.connect(func(number):Preferences.set_volume(bus,number/100.0);value.text=str(int(number))+"%";track.value=number)
	var preview := Button.new()
	preview.text = "试听音效"
	preview.custom_minimum_size.y = 48
	preview.pressed.connect(func():Sfx.play("ui"))
	audio.add_child(preview)
	var scroll := ScrollContainer.new()
	scroll.name = "操作"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",8)
	scroll.add_child(rows)
	for action in Preferences.ACTION_NAMES:
		var row := HBoxContainer.new()
		rows.add_child(row)
		var label := Label.new()
		label.text = Preferences.ACTION_NAMES[action]
		label.custom_minimum_size = Vector2(400,48)
		row.add_child(label)
		var button := Button.new()
		button.text = Preferences.bindings[action].as_text()
		button.custom_minimum_size = Vector2(340,48)
		var id: String = action
		button.pressed.connect(func():
			if not listening.is_empty():_refresh()
			listening=id;button.text="按下新的按键或鼠标键")
		row.add_child(button)
		binding_buttons[action]=button
	var restore := Button.new()
	restore.text = "恢复默认设置"
	restore.custom_minimum_size.y = 48
	restore.pressed.connect(func():Preferences.reset_bindings();Preferences.volumes={"Master":0.8,"Music":0.55,"SFX":0.65};Preferences.apply_audio();Preferences.save_preferences();closed.emit())
	column.add_child(restore)
	close.grab_focus()
func _refresh() -> void:
	for action in binding_buttons:binding_buttons[action].text=Preferences.bindings[action].as_text()
func _input(event: InputEvent) -> void:
	if listening.is_empty():return
	if not (event is InputEventKey or event is InputEventMouseButton) or not event.pressed:return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.keycode==KEY_ESCAPE:
		listening="";_refresh();return
	var error := Preferences.rebind(listening,event)
	if error.is_empty():listening="";_refresh()
	else:binding_buttons[listening].text=error
