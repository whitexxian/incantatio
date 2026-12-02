extends CanvasLayer
## Interface controller. Builds the HUD and every overlay from academy/ui and feeds
## them the academy's state; rules stay in the academy and the original scripts.
const Kit = preload("res://academy/ui/ui_kit.gd")
const Icon = preload("res://academy/ui/icon.gd")
const Hud = preload("res://academy/ui/hud.gd")
const Research = preload("res://academy/ui/research.gd")
const Codex = preload("res://academy/ui/codex.gd")
const Settings = preload("res://academy/ui/settings.gd")
const Archive = preload("res://academy/ui/archive.gd")
const Map = preload("res://academy/ui/map.gd")

var academy
var base: Control
var hud
var composer
var grimoire
var modal: Control
var slot_stamp := ""
var overlay_kind := ""
var dialogue_lines: Array = []
var dialogue_index := 0
var dialogue_body: Label
var dialogue_page: Label
var dialogue_tween: Tween

func setup(academy_root) -> void:
	academy = academy_root
	if is_node_ready():refresh_slots()

func _ready() -> void:
	layer = 20
	base = Control.new()
	base.name = "AcademyInterface"
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.theme = Kit.theme()
	base.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(base)
	hud = Hud.new()
	base.add_child(hud)
	hud.slot_selected.connect(func(i):academy.select_slot(i))
	hud.wand_toggled.connect(func():academy.toggle_wand())
	hud.research_requested.connect(func():academy.toggle_research(true))
	hud.grimoire_requested.connect(toggle_grimoire)
	hud.menu_requested.connect(open_menu)
	hud.interact_requested.connect(func():academy.interact())
	composer = Research.new()
	base.add_child(composer)
	composer.hide()
	composer.spell_changed.connect(func():
		if academy != null and composer.visible:academy.refresh_preview(composer.get_text()))
	composer.slot_saved.connect(func(i):
		academy.select_slot(i)
		refresh_slots()
		academy.save_progress(false)
		toast("已记忆到第 %d 枚咒印"%(i+1)))
	composer.request_close.connect(func():academy.toggle_research(false))
	composer.request_grimoire.connect(toggle_grimoire)
	composer.request_hint.connect(func():academy.show_hint())
	grimoire = Codex.new()
	base.add_child(grimoire)
	grimoire.hide()
	grimoire.closed.connect(close_overlay)
	modal = Control.new()
	modal.name = "ModalLayer"
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.add_child(modal)
	base.move_child(hud,-1)
	if academy != null:refresh_slots()

func _process(_delta: float) -> void:
	if academy == null or hud == null:return
	var blocked: bool = not overlay_kind.is_empty()
	hud.chrome.visible = not blocked
	if blocked:return
	var player = academy.player_model
	if player != null:hud.show_feedback(player,academy.preview,academy.equipped_parse)
	var state = academy.state
	hud.show_enemy(state.world.enemy if state != null and state.lv.get("mode","") == "duel" and not state.finished else null)
	hud.show_prompt(academy.interaction_prompt())
	_update_tracker()
	var stamp: String = JSON.stringify(Game.save.slots)+str(academy.slot_index)+str(academy.wand_drawn)
	if stamp != slot_stamp:refresh_slots()

func _input(event: InputEvent) -> void:
	if academy == null or academy.scripted:return
	if overlay_kind == "dialogue":
		var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if click or Preferences.matches(event,"interact") or Preferences.matches(event,"jump") or Preferences.matches(event,"research"):
			get_viewport().set_input_as_handled()
			_advance_dialogue()
	elif overlay_kind == "grimoire" and Preferences.matches(event,"grimoire"):
		get_viewport().set_input_as_handled()
		close_overlay()

func refresh_slots() -> void:
	if academy == null or hud == null:return
	hud.show_slots(Game.save.slots,academy.slot_index,academy.wand_drawn)
	slot_stamp = JSON.stringify(Game.save.slots)+str(academy.slot_index)+str(academy.wand_drawn)

func _update_tracker() -> void:
	var state = academy.state
	if state == null:
		hud.show_tracker("学院入口" if academy.current_id == "entrance" else "学院回廊",[],[])
		return
	var objectives: Array = []
	for objective in state.lv.get("objectives",[]):
		objectives.append({"text":objective.text,"state":"done" if state.finished or objective.get("done",false) else "open"})
	var optional: Array = []
	for seal in state.lv.get("seals",[]):
		var passed: bool = seal.check in Game.seals_of(academy.current_id) if state.finished else state.seal_ok(seal.check)
		# "Without / at most" seals hold until broken; the others are earned by doing.
		var conservative: bool = seal.check.begins_with("no_") or seal.check.begins_with("max_") or seal.check.begins_with("hp_")
		optional.append({"text":seal.text,"state":"done" if passed and (state.finished or not conservative) else "failed" if not passed and (state.finished or conservative) else "open"})
	hud.show_tracker(state.lv.title,objectives,optional)

func toast(text: String) -> void:
	if hud != null:hud.toast(text)

func announce(title: String, note := "") -> void:
	if hud != null:hud.announce(title,note)

func open_research(open := true) -> void:
	if not open:
		if overlay_kind == "research":close_overlay()
		return
	_clear_overlays()
	overlay_kind = "research"
	academy.set_overlay(true)
	composer.show()
	composer.setup(academy.known,academy.state.lv.get("ban",[]) if academy.state != null else [])
	composer.select_slot(academy.slot_index)
	composer.line.grab_focus()
	academy.refresh_preview(composer.get_text())

func toggle_grimoire() -> void:
	if overlay_kind == "grimoire":
		close_overlay()
		return
	_clear_overlays()
	overlay_kind = "grimoire"
	academy.set_overlay(true)
	grimoire.open(academy.known)

func close_overlay() -> void:
	_clear_overlays()
	if academy != null:academy.set_overlay(false)

func _clear_overlays() -> void:
	composer.hide()
	grimoire.hide()
	if dialogue_tween != null:dialogue_tween.kill()
	for child in modal.get_children():
		modal.remove_child(child)
		child.queue_free()
	overlay_kind = ""

func _open(kind: String, screen: Control) -> void:
	_clear_overlays()
	overlay_kind = kind
	academy.set_overlay(true)
	modal.add_child(screen)
	if screen.has_signal("closed"):screen.closed.connect(close_overlay)

func open_map() -> void:_open("map",Map.new(academy))
func open_settings() -> void:_open("settings",Settings.new())
func open_archive() -> void:_open("archive",Archive.new(academy.current_id if academy.state != null else ""))

func open_menu() -> void:
	if overlay_kind == "menu":
		close_overlay()
		return
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := TextureRect.new()
	shade.texture = Kit.fade(Color(0.03,0.02,0.06,0.9),Color(0.03,0.02,0.06,0.45))
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(shade)
	var column := VBoxContainer.new()
	column.position = Vector2(104,96)
	column.size = Vector2(300,0)
	column.add_theme_constant_override("separation",6)
	screen.add_child(column)
	column.add_child(Kit.label(academy.Story.TITLE,44,Kit.GOLD,"title"))
	column.add_child(Kit.label(academy.Story.CHAPTER,15,Kit.MUTED))
	column.add_child(Kit.rule())
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	column.add_child(gap)
	var first: Button
	var to_entrance := func():
		close_overlay()
		academy.return_to_entrance()
	for entry in [["继续探索",close_overlay],["保存进度",func():academy.save_progress()],["学院导览",open_map],["课程档案",open_archive],["设置",open_settings],["回学院入口",to_entrance]]:
		var item := Kit.button(entry[0],entry[1])
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.custom_minimum_size = Vector2(300,50)
		item.add_theme_font_size_override("font_size",20)
		column.add_child(item)
		# The hovered or focused entry steps forward, as a cursor would.
		var slide := func(inset: float):item.create_tween().tween_property(item.get_theme_stylebox("normal"),"content_margin_left",inset,0.12)
		item.add_theme_stylebox_override("normal",item.get_theme_stylebox("normal").duplicate())
		for pair in [[item.mouse_entered,30.0],[item.focus_entered,30.0],[item.mouse_exited,16.0],[item.focus_exited,16.0]]:pair[0].connect(slide.bind(pair[1]))
		if first == null:first = item
	var summary := PanelContainer.new()
	summary.position = Vector2(820,150)
	summary.custom_minimum_size = Vector2(340,0)
	summary.add_theme_stylebox_override("panel",Kit.surface(24))
	screen.add_child(summary)
	var facts := VBoxContainer.new()
	facts.add_theme_constant_override("separation",14)
	summary.add_child(facts)
	var order := Levels.order()
	var earned := 0
	var available := 0
	for id in order:
		earned += Game.seals_of(id).size()
		available += Levels.get_level(id).get("seals",[]).size()
	var place: String = academy.state.lv.title if academy.state != null else "学院入口" if academy.current_id == "entrance" else "学院回廊"
	for fact in [["所在",place],["课程","%d / %d"%[order.filter(func(id):return Game.is_done(id)).size(),order.size()]],["词汇","%d / %d"%[academy.known.size(),Lex.WORDS.size()]],["解法印记","%d / %d"%[earned,available]]]:
		var row := HBoxContainer.new()
		facts.add_child(row)
		var name_ := Kit.label(fact[0],14,Kit.MUTED)
		name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_)
		row.add_child(Kit.label(fact[1],18,Kit.TEXT,"title"))
	_open("menu",screen)
	Kit.reveal(column,0,0.25)
	Kit.reveal(summary,10,0.3)
	first.grab_focus()

## Teaching staff bring the mentor's portrait; notices, rivals and narration (an
## empty speaker) do not.
func show_dialogue(who: String, lines) -> void:
	dialogue_lines = Array(lines) if lines is Array else [str(lines)]
	if dialogue_lines.is_empty():
		close_overlay()
		return
	dialogue_index = 0
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := TextureRect.new()
	shade.texture = Kit.fade(Color(0.03,0.02,0.06,0),Color(0.03,0.02,0.06,0.7),true)
	shade.position = Vector2(0,360)
	shade.size = Vector2(1280,360)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(shade)
	var box := Panel.new()
	box.name = "NpcDialogue"
	box.position = Vector2(190,520)
	box.size = Vector2(900,172)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel",Kit.surface(0))
	screen.add_child(box)
	var left := 40.0
	if who.contains("导师") or who.contains("教授") or who.contains("院长"):
		var portrait := TextureRect.new()
		var crop := AtlasTexture.new()
		crop.atlas = load("res://assets/characters/hd/mentor_48.png")
		crop.region = Rect2(0,0,48,52)
		portrait.texture = crop
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.position = Vector2(20,8)
		portrait.size = Vector2(144,156)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(portrait)
		left = 184.0
	var speaker := Kit.label(who if not who.is_empty() else academy.Story.CHAPTER,20 if not who.is_empty() else 15,Kit.GOLD if not who.is_empty() else Kit.MUTED,"title" if not who.is_empty() else "body")
	speaker.position = Vector2(left,18)
	box.add_child(speaker)
	var line := Kit.rule(Color(Kit.LINE,0.35))
	line.position = Vector2(left,50)
	line.size = Vector2(860-left,1)
	box.add_child(line)
	dialogue_body = Kit.label("",18)
	dialogue_body.position = Vector2(left,60)
	dialogue_body.size = Vector2(860-left,84)
	dialogue_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_body.add_theme_constant_override("line_spacing",8)
	box.add_child(dialogue_body)
	dialogue_page = Kit.label("",13,Kit.FAINT)
	dialogue_page.position = Vector2(760,142)
	dialogue_page.size = Vector2(76,20)
	dialogue_page.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(dialogue_page)
	var more := Icon.new("down",18,Kit.GOLD)
	more.position = Vector2(846,140)
	more.size = Vector2(18,18)
	box.add_child(more)
	var bob := more.create_tween().set_loops()
	bob.tween_property(more,"position:y",145.0,0.45).set_trans(Tween.TRANS_SINE)
	bob.tween_property(more,"position:y",140.0,0.45).set_trans(Tween.TRANS_SINE)
	_open("dialogue",screen)
	Kit.reveal(box,18,0.22)
	_update_dialogue()

func _advance_dialogue() -> void:
	if dialogue_body.visible_ratio < 1.0:
		if dialogue_tween != null:dialogue_tween.kill()
		dialogue_body.visible_ratio = 1.0
		return
	dialogue_index += 1
	if dialogue_index >= dialogue_lines.size():close_overlay()
	else:_update_dialogue()

func _update_dialogue() -> void:
	var text := str(dialogue_lines[dialogue_index])
	dialogue_body.text = text
	dialogue_page.text = "%d / %d"%[dialogue_index+1,dialogue_lines.size()]
	dialogue_body.visible_ratio = 0.0
	if dialogue_tween != null:dialogue_tween.kill()
	dialogue_tween = create_tween()
	dialogue_tween.tween_property(dialogue_body,"visible_ratio",1.0,text.length()/48.0)
