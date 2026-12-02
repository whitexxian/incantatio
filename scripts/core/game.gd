extends Node
## Global state: fonts, theme, progress and the player's spell journal.

const SAVE_PATH := "user://incantatio_topdown_save.json"
var save_to_disk := true
var equipped_slot := 0
var art_pack := "retro"

var font_ui: Font
var font_rune: Font
var font_title: Font
var theme: Theme
var save := {"done": {}, "seals": {}, "spells": {}, "slots": ["", "", "", ""], "records": {}}

const INK := Color(0.09, 0.075, 0.13, 0.96)
const GOLD := Color(0.86, 0.7, 0.42)
const PARCH := Color(0.93, 0.88, 0.76)
const TEXT := Color(0.93, 0.9, 0.84)


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pack=") and arg.trim_prefix("--pack=") in ["retro"]:
			art_pack = arg.trim_prefix("--pack=")
	var ui: FontFile=load("res://assets/fonts/NotoSansCJKsc-Regular.otf")
	var serif: FontFile=load("res://assets/fonts/NotoSerifCJKsc-Regular.otf")
	ui.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
	serif.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
	font_ui=ui;font_title=serif;font_rune=serif

	_build_theme()
	load_game()


const PixelUI = preload("res://scripts/ui/academy_ui.gd")

func _build_theme() -> void:
	theme = Theme.new()
	theme.default_font = font_ui
	theme.default_font_size = 18
	for type in ["Panel","PanelContainer","PopupPanel","PopupMenu","TooltipPanel"]:
		theme.set_stylebox("panel",type,PixelUI.skin("book_frame" if type=="PanelContainer" else "panel",16))
	for type in ["Button","OptionButton","MenuButton"]:
		for state in ["normal","hover","pressed","disabled","focus"]:
			theme.set_stylebox(state,type,PixelUI.skin("panel" if state=="normal" else state,10))
		theme.set_color("font_color",type,TEXT)
		theme.set_color("font_hover_color",type,Color("#fff0cc"))
		theme.set_color("font_pressed_color",type,Color("#fff0cc"))
		theme.set_color("font_disabled_color",type,Color("#8c8492"))
	theme.set_color("font_color","Label",TEXT)
	theme.set_color("default_color","RichTextLabel",TEXT)
	theme.set_color("font_color","TooltipLabel",TEXT)
	theme.set_stylebox("normal","LineEdit",PixelUI.skin("paper",14))
	theme.set_stylebox("focus","LineEdit",PixelUI.skin("paper",14))
	theme.set_color("font_color","LineEdit",Color("#302638"))
	theme.set_color("font_placeholder_color","LineEdit",Color("#76525b"))
	theme.set_color("caret_color","LineEdit",Color("#302638"))
	theme.set_font("font","LineEdit",font_rune)
	theme.set_font_size("font_size","LineEdit",24)
	theme.set_stylebox("panel","TabContainer",PixelUI.skin("panel",18))
	for state in ["selected","unselected","hovered","disabled","focus"]:
		theme.set_stylebox("tab_"+state,"TabContainer",PixelUI.skin("selected" if state=="selected" else "hover" if state in ["hovered","focus"] else "disabled" if state=="disabled" else "panel",12))
	theme.set_color("font_selected_color","TabContainer",Color("#fff0cc"))
	theme.set_color("font_unselected_color","TabContainer",TEXT)
	for type in ["VScrollBar","HScrollBar"]:
		theme.set_stylebox("scroll",type,PixelUI.meter())
		for state in ["grabber","grabber_highlight","grabber_pressed"]:
			theme.set_stylebox(state,type,PixelUI.meter("mana"))
	theme.set_stylebox("hover","PopupMenu",PixelUI.skin("hover",8))
	theme.set_stylebox("separator","HSeparator",PixelUI.meter("cast"))


# ------------------------------------------------------------------ progress
func load_game(path := SAVE_PATH) -> void:
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		for k in data.keys():
			save[k] = data[k]
	while save["slots"].size() < 4:
		save["slots"].append("")


func save_game(path := SAVE_PATH) -> void:
	if not save_to_disk:
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(save))


func reset_progress() -> void:
	equipped_slot = 0
	save = {"done": {}, "seals": {}, "spells": {}, "slots": ["", "", "", ""], "records": {}}
	save_game()


func is_done(id: String) -> bool:
	return save["done"].has(id)


func is_unlocked(id: String) -> bool:
	if id == "lab":
		return is_done("l1")
	var order := Levels.order()
	var i := order.find(id)
	if i <= 0:
		return true
	return is_done(order[i - 1])


func known_words_for(id: String) -> Dictionary:
	var out := {}
	for lid in Levels.order():
		var lv := Levels.get_level(lid)
		for w in lv.get("new_words", []):
			out[w] = true
		if lid == id:
			break
	return out


## Words for the laboratory: everything taught up to the furthest unlocked lesson.
func lab_words() -> Dictionary:
	var out := {}
	for lid in Levels.order():
		if not is_unlocked(lid):
			break
		for w in Levels.get_level(lid).get("new_words", []):
			out[w] = true
	return out


func record_spell(text: String, zh: String, cast := true) -> bool:
	var key := " ".join(SpellParser.tokenize(text))
	var isnew: bool = not save["spells"].has(key)
	if isnew:
		save["spells"][key] = {"zh": zh, "n": 0}
	if cast:
		save["spells"][key]["n"] = int(save["spells"][key]["n"]) + 1
	return isnew


func complete(id: String, seals: Array, result: Dictionary) -> void:
	save["done"][id] = true
	var have: Array = save["seals"].get(id, [])
	for s in seals:
		if not s in have:
			have.append(s)
	save["seals"][id] = have
	if not save.has("records"):
		save["records"] = {}
	save["records"][id] = result
	save_game()


func seals_of(id: String) -> Array:
	return save["seals"].get(id, [])


func record_for(id: String) -> Dictionary:
	return save.get("records", {}).get(id, {})
