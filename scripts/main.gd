extends Node
## Screen manager: title → academy map → level.

var current: Node
var layer: CanvasLayer


func _ready() -> void:
	get_window().title = "魔咒学 · Incantatio · 俯视版"
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(_quit_game)
	show_title()


func _swap(n: Node) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if current != null:
		current.queue_free()
	current = n
	add_child(n)


func _ui_root() -> Control:
	var c := Control.new()
	c.theme = Game.theme
	c.z_index = 100
	c.size = Vector2(1280,720)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	return c


func show_title() -> void:
	var root := _ui_root()
	_swap(root)
	var room := preload("res://scenes/academy/archive_classroom.tscn").instantiate()
	room.z_as_relative = false
	room.position = Vector2(0,100)
	root.add_child(room)
	var apprentice := Sprite2D.new()
	apprentice.texture = Wizard.APPRENTICE_SHEET
	apprentice.hframes = 10
	apprentice.vframes = 4
	apprentice.centered = false
	apprentice.offset = -Wizard.APPRENTICE_FEET
	apprentice.scale = Vector2(2,2)
	apprentice.position = Vector2(460,380)
	room.get_node("Fixtures").add_child(apprentice)
	var shade := ColorRect.new()
	shade.color = Color(0.04,0.025,0.07,0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var UI = preload("res://scripts/ui/academy_ui.gd")
	var menu := Panel.new()
	menu.position = Vector2(776,80)
	menu.size = Vector2(408,560)
	menu.add_theme_stylebox_override("panel",UI.skin("book_frame",24))
	root.add_child(menu)
	UI.add_icon(menu,"quill",Vector2(176,30))
	var title := Label.new()
	title.text = "魔咒学"
	title.position = Vector2(24,100)
	title.size = Vector2(360,96)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font",Game.font_title)
	title.add_theme_font_size_override("font_size",64)
	title.add_theme_color_override("font_color",Game.GOLD.lightened(0.2))
	menu.add_child(title)
	var vb := VBoxContainer.new()
	vb.position = Vector2(48,260)
	vb.size = Vector2(312,0)
	vb.add_theme_constant_override("separation",20)
	menu.add_child(vb)
	for action in [["继续学业" if not Game.save.done.is_empty() else "入学",show_map],["设置",_open_settings],["退出",_quit_game]]:
		var button := Button.new()
		button.text = action[0]
		button.custom_minimum_size = Vector2(312,64)
		button.pressed.connect(action[1])
		vb.add_child(button)
	vb.get_child(0).grab_focus()


func show_map() -> void:
	Sfx.play("ui")
	var m := AcademyMap.new()
	m.theme = Game.theme
	_swap(m)
	m.play.connect(start_level)
	m.back.connect(show_title)


func start_level(id: String) -> void:
	Sfx.play("ui")
	var ls := LevelScene.new()
	ls.process_mode = Node.PROCESS_MODE_PAUSABLE
	_swap(ls)
	ls.start(id)
	ls.exit_to_map.connect(func(): call_deferred("show_map"))
	ls.goto_level.connect(func(nid): call_deferred("start_level", nid))

func _open_settings() -> void:
	var settings := preload("res://scripts/ui/settings.gd").new()
	settings.closed.connect(settings.queue_free)
	current.add_child(settings)

func _quit_game() -> void:
	Music.stop()
	Music.stream=null
	for player in Sfx.players:player.stop();player.stream=null
	Sfx.streams.clear()
	await get_tree().create_timer(0.1,true).timeout
	get_tree().quit()
