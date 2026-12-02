extends RefCounted
## Academy interface kit: one palette, three type roles and hairline surfaces.
## Every screen in academy/ui builds from these pieces only.
const INK := Color("#15121d")
const INK_RAISED := Color("#221d2d")
const INK_HOVER := Color("#2e2739")
const LINE := Color("#b9975f")
const GOLD := Color("#ecd09a")
const TEXT := Color("#f2ebde")
const MUTED := Color("#a79f99")
const FAINT := Color("#6f6877")
const ROSE := Color("#e0707a")
const TEAL := Color("#6fcfc6")
const SHADOW := Color(0.04,0.03,0.07,0.85)
## Vocabulary shelves, one part of speech per row; the single-word particles share one.
const POS_GROUPS := [["动词",["verb"]],["代词",["pron"]],["形体",["kind"]],["材质",["mat"]],["性质",["qual"]],["方位",["loc"]],["虚词",["det","neg","conj","rel","into"]]]

static var _fonts := {}
static var _theme: Theme
static var _seal_paths := {}
static var _textures := {}

static func font(kind := "body") -> Font:
	return Game.font_title if kind=="title" else Game.font_rune if kind=="rune" else Game.font_ui

static func flat(color: Color, radius := 8.0, border := Color.TRANSPARENT, border_width := 0, pad := 0.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	box.corner_detail = 6
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_content_margin_all(pad)
	box.anti_aliasing = true
	return box

static func surface(pad := 24.0) -> StyleBoxFlat:
	var box := flat(Color(INK,0.95),14,Color(LINE,0.55),1,pad)
	box.shadow_color = Color(0,0,0,0.45)
	box.shadow_size = 18
	return box

static func underline(color: Color, width := 1) -> StyleBoxFlat:
	var box := flat(Color.TRANSPARENT,0,color,0,6)
	box.border_width_bottom = width
	return box

static func theme() -> Theme:
	if _theme != null:return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 16
	t.set_color("font_color","Label",TEXT)
	t.set_color("default_color","RichTextLabel",TEXT)
	t.set_constant("line_separation","RichTextLabel",6)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var box := flat(Color.TRANSPARENT,8,Color.TRANSPARENT,0,10)
		if state == "hover":box.bg_color = Color(INK_HOVER,0.9)
		elif state == "pressed":box.bg_color = Color(LINE,0.28)
		elif state == "focus":
			box.border_color = Color(GOLD,0.7)
			box.set_border_width_all(1)
		box.content_margin_left = 16
		box.content_margin_right = 16
		t.set_stylebox(state,"Button",box)
	t.set_color("font_color","Button",TEXT)
	for tint in ["font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:t.set_color(tint,"Button",GOLD)
	t.set_color("font_disabled_color","Button",FAINT)
	t.set_stylebox("panel","TooltipPanel",flat(Color(INK,0.97),8,Color(LINE,0.6),1,12))
	t.set_color("font_color","TooltipLabel",TEXT)
	t.set_font_size("font_size","TooltipLabel",14)
	t.set_stylebox("normal","LineEdit",underline(Color(LINE,0.55)))
	t.set_stylebox("focus","LineEdit",underline(GOLD,2))
	t.set_stylebox("read_only","LineEdit",underline(Color(LINE,0.3)))
	t.set_font("font","LineEdit",font("rune"))
	t.set_font_size("font_size","LineEdit",28)
	t.set_color("font_color","LineEdit",TEXT)
	t.set_color("font_placeholder_color","LineEdit",FAINT)
	t.set_color("caret_color","LineEdit",GOLD)
	t.set_color("selection_color","LineEdit",Color(LINE,0.4))
	for bar in ["VScrollBar","HScrollBar"]:
		var groove := flat(Color(1,1,1,0.04),3)
		groove.content_margin_left = 3
		groove.content_margin_right = 3
		t.set_stylebox("scroll",bar,groove)
		t.set_stylebox("grabber",bar,flat(Color(LINE,0.5),3))
		t.set_stylebox("grabber_highlight",bar,flat(Color(LINE,0.8),3))
		t.set_stylebox("grabber_pressed",bar,flat(GOLD,3))
	var track := flat(Color(1,1,1,0.10),2)
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	t.set_stylebox("slider","HSlider",track)
	t.set_stylebox("grabber_area","HSlider",flat(TEAL,2))
	t.set_stylebox("grabber_area_highlight","HSlider",flat(TEAL,2))
	t.set_icon("grabber","HSlider",dot(18,GOLD))
	t.set_icon("grabber_highlight","HSlider",dot(22,GOLD))
	t.set_icon("grabber_disabled","HSlider",dot(18,FAINT))
	_theme = t
	return t

static func dot(diameter: int, color: Color) -> Texture2D:
	var key := "dot%d%s"%[diameter,color.to_html()]
	if _textures.has(key):return _textures[key]
	var image := Image.create(diameter*3,diameter*3,false,Image.FORMAT_RGBA8)
	var half := diameter*1.5
	for y in image.get_height():
		for x in image.get_width():
			image.set_pixel(x,y,Color(color,clampf(half-1.0-Vector2(x+0.5-half,y+0.5-half).length(),0,1)))
	image.resize(diameter,diameter,Image.INTERPOLATE_LANCZOS)
	_textures[key] = ImageTexture.create_from_image(image)
	return _textures[key]

static func fade(from: Color, to: Color, vertical := false) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0,from)
	gradient.set_color(1,to)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	if vertical:
		texture.fill_from = Vector2(0,0)
		texture.fill_to = Vector2(0,1)
	return texture

static func label(text: String, size := 16, color := TEXT, kind := "body") -> Label:
	var item := Label.new()
	item.text = text
	item.add_theme_font_override("font",font(kind))
	item.add_theme_font_size_override("font_size",size)
	item.add_theme_color_override("font_color",color)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item

## Text that sits directly on the 3D scene: a dark rim keeps it legible on any floor.
static func on_world(item: Control) -> Control:
	item.add_theme_color_override("font_outline_color",SHADOW)
	item.add_theme_constant_override("outline_size",5)
	item.add_theme_color_override("font_shadow_color",Color(0,0,0,0.5))
	item.add_theme_constant_override("shadow_offset_y",2)
	item.add_theme_constant_override("shadow_offset_x",0)
	return item

static func rule(color := Color(LINE,0.45)) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size = Vector2(0,1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line

static func button(text: String, callback: Callable, kind := "ghost") -> Button:
	var item := Button.new()
	item.text = text
	item.custom_minimum_size = Vector2(0,44)
	style_button(item,kind)
	item.pressed.connect(func():
		Sfx.play("ui")
		callback.call())
	return item

static func style_button(item: Button, kind: String) -> void:
	if kind == "primary":
		for state in ["normal","hover","pressed","disabled","focus"]:
			var box := flat(LINE if state == "normal" else GOLD,8,Color.TRANSPARENT,0,10)
			if state == "disabled":box.bg_color = Color(1,1,1,0.07)
			if state == "focus":box = flat(Color.TRANSPARENT,8,TEXT,1,10)
			item.add_theme_stylebox_override(state,box)
		for tint in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:item.add_theme_color_override(tint,INK)
	elif kind == "outline":
		for state in ["normal","hover","pressed","disabled","focus"]:
			var box := flat(Color.TRANSPARENT,8,Color(LINE,0.5),1,10)
			if state == "hover":box.bg_color = Color(INK_HOVER,0.9)
			if state == "pressed":box.bg_color = Color(LINE,0.28)
			if state == "disabled":box.border_color = Color(1,1,1,0.10)
			if state == "focus":box.border_color = GOLD
			box.content_margin_left = 16
			box.content_margin_right = 16
			item.add_theme_stylebox_override(state,box)

static func key_text(event: InputEvent) -> String:
	if event is InputEventMouseButton:return {MOUSE_BUTTON_LEFT:"左键",MOUSE_BUTTON_RIGHT:"右键",MOUSE_BUTTON_MIDDLE:"中键"}.get(event.button_index,"鼠标 %d"%event.button_index)
	if not event is InputEventKey:return "?"
	var text := OS.get_keycode_string(event.keycode)
	text = {"Escape":"Esc","Space":"空格"}.get(text,text)
	return ("Ctrl + " if event.ctrl_pressed else "")+("Shift + " if event.shift_pressed else "")+("Alt + " if event.alt_pressed else "")+text

static func keycap(event: InputEvent) -> Label:
	var cap := label(key_text(event),13,INK)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.custom_minimum_size = Vector2(24,22)
	var box := flat(GOLD,5)
	box.content_margin_left = 7
	box.content_margin_right = 7
	cap.add_theme_stylebox_override("normal",box)
	return cap

static func short_name(spell: String) -> String:
	var words := spell.split(" ",false)
	if words.is_empty():return ""
	var verb: String = Lex.WORDS.get(words[0],{}).get("zh",words[0])
	var subject := ""
	for word in words.slice(1):
		if word in ["ad","ab","super","in"]:break
		if Lex.pos_of(word) in ["kind","pron","mat","qual"]:subject = Lex.WORDS[word].zh
	if "omnis" in words:subject = "全部"+subject
	return verb if subject.is_empty() else verb+" · "+subject

static func word_color(word: String) -> Color:
	return Lex.color_of(word) if Lex.WORDS.has(word) else MUTED

static func seal_paths() -> Dictionary:
	if _seal_paths.is_empty():
		_seal_paths = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/runes/seal_components.json")).paths
	return _seal_paths

## Hover lifts a control slightly and a press settles it; both ease back.
static func springy(item: Control, lift := 1.08) -> void:
	var to := func(target: float, time: float):
		item.pivot_offset = item.size/2
		var tween := item.create_tween()
		tween.tween_property(item,"scale",Vector2.ONE*target,time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	item.mouse_entered.connect(func():to.call(lift,0.16))
	item.mouse_exited.connect(func():to.call(1.0,0.16))
	if item is BaseButton:
		item.button_down.connect(func():to.call(0.94,0.07))
		item.button_up.connect(func():to.call(lift if item.is_hovered() else 1.0,0.18))

## Panels arrive: a short fade while rising into place.
static func reveal(item: Control, rise := 14.0, time := 0.2) -> void:
	var home := item.position
	item.modulate.a = 0
	item.position = home+Vector2(0,rise)
	var tween := item.create_tween().set_parallel(true)
	tween.tween_property(item,"modulate:a",1.0,time)
	tween.tween_property(item,"position",home,time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

static func vignette() -> TextureRect:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0,.62,1])
	gradient.colors = PackedColorArray([Color(0,0,0,0),Color(.02,.01,.05,0),Color(.02,.01,.05,.5)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(.5,.5)
	texture.fill_to = Vector2(1.08,.5)
	texture.width = 320
	texture.height = 180
	var shade := TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return shade