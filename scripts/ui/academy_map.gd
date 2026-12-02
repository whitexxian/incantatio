class_name AcademyMap
extends Control
## The curriculum: chapters, lessons, duels, the laboratory and your progress.

signal play(id)
signal back
const CourseArchive = preload("res://scripts/ui/course_archive.gd")

var grimoire: Grimoire
var reset_armed := false


const UI = preload("res://scripts/ui/academy_ui.gd")
var lessons: VBoxContainer
var chapter_buttons: Array[Button] = []

func _ready() -> void:
	size = Vector2(1280,720)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var background := TextureRect.new()
	var backdrop: AtlasTexture = UI.atlas("panel").duplicate()
	backdrop.region = Rect2(backdrop.region.position+Vector2(16,16),Vector2(32,32))
	background.texture = backdrop
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.size = Vector2(1280,720)
	background.stretch_mode = TextureRect.STRETCH_TILE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var book := Panel.new()
	book.position = Vector2(80,40)
	book.size = Vector2(1120,640)
	book.add_theme_stylebox_override("panel",UI.skin("book_frame",20))
	add_child(book)
	UI.add_icon(book,"book",Vector2(28,20))
	var title := Label.new()
	title.text = "学院课程"
	title.position = Vector2(86,24)
	title.add_theme_font_override("font",Game.font_title)
	title.add_theme_font_size_override("font_size",32)
	book.add_child(title)
	var chapters := VBoxContainer.new()
	chapters.position = Vector2(32,100)
	chapters.size = Vector2(244,392)
	chapters.add_theme_constant_override("separation",12)
	book.add_child(chapters)
	for i in Levels.CHAPTERS.size():
		var button := Button.new()
		button.text = Levels.CHAPTERS[i].name
		button.custom_minimum_size = Vector2(244,64)
		button.toggle_mode = true
		button.pressed.connect(func():_show_chapter(i))
		button.add_theme_stylebox_override("pressed",UI.skin("selected",12))
		chapters.add_child(button)
		chapter_buttons.append(button)
	lessons = VBoxContainer.new()
	lessons.position = Vector2(328,100)
	lessons.size = Vector2(744,400)
	lessons.add_theme_constant_override("separation",14)
	book.add_child(lessons)
	var known := Game.lab_words()
	var stat := Button.new()
	stat.text = "已学词汇 %d / %d    ·    咒语手札 %d"%[known.size(),Lex.WORDS.size(),Game.save.spells.size()]
	stat.position = Vector2(328,508)
	stat.size = Vector2(744,36)
	stat.icon = UI.icon("book")
	stat.tooltip_text = "查看已学词汇与咒语手札"
	stat.pressed.connect(_open_grimoire)
	stat.add_theme_font_size_override("font_size",16)
	book.add_child(stat)
	var bottom := HBoxContainer.new()
	bottom.position = Vector2(32,560)
	bottom.add_theme_constant_override("separation",12)
	book.add_child(bottom)
	var actions := [["实验室",func():play.emit("lab")],["魔典",_open_grimoire],["课程档案",_open_course_archive],["返回标题",func():back.emit()]]
	for i in actions.size():
		var button := Button.new()
		button.text = actions[i][0]
		button.custom_minimum_size = Vector2(172,48)
		button.pressed.connect(actions[i][1])
		if i==0:button.disabled = not Game.is_unlocked("lab")
		bottom.add_child(button)
	var reset := Button.new()
	reset.text = "重置进度"
	reset.custom_minimum_size = Vector2(172,48)
	reset.pressed.connect(func():
		if reset_armed:Game.reset_progress();back.emit()
		else:reset_armed=true;reset.text="再点一次确认")
	bottom.add_child(reset)
	grimoire = Grimoire.new()
	grimoire.hide()
	grimoire.closed.connect(func():grimoire.hide())
	add_child(grimoire)
	var selected := 0
	for i in Levels.CHAPTERS.size():
		if Game.is_unlocked(Levels.CHAPTERS[i].levels[0]):selected=i
	_show_chapter(selected)
	chapter_buttons[selected].grab_focus()

func _show_chapter(index: int) -> void:
	for i in chapter_buttons.size():chapter_buttons[i].set_pressed_no_signal(i==index)
	for child in lessons.get_children():lessons.remove_child(child);child.queue_free()
	var chapter: Dictionary = Levels.CHAPTERS[index]
	for id in chapter.levels:
		var level := Levels.get_level(id)
		var button := Button.new()
		button.custom_minimum_size = Vector2(744,76)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_constant_override("h_separation",16)
		button.icon = UI.icon("sword" if level.get("mode","")=="duel" else "check" if Game.is_done(id) else "quill" if Game.is_unlocked(id) else "lock")
		button.text = level.title
		button.disabled = not Game.is_unlocked(id)
		var found := Game.seals_of(id)
		var marks := ""
		for seal in level.get("seals",[]):marks += ("已获 · " if seal.check in found else "未获 · ")+seal.text+"\n"
		button.tooltip_text = marks.strip_edges()
		var course: String = id
		button.pressed.connect(func():play.emit(course))
		lessons.add_child(button)


func _open_grimoire() -> void:
	grimoire.open(Game.lab_words())


func _open_course_archive() -> void:
	var archive := CourseArchive.new()
	archive.closed.connect(archive.queue_free)
	add_child(archive)
