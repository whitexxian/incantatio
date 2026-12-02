extends Control
## Adventure HUD. The room stays the subject: hearts and focus top-left, the course
## tracker fading in from the right edge, four memory seals bottom-centre, and
## short-lived messages. Nothing here owns game rules.
signal slot_selected(index: int)
signal wand_toggled
signal research_requested
signal grimoire_requested
signal menu_requested
signal interact_requested
const Kit = preload("res://academy/ui/ui_kit.gd")
const Icon = preload("res://academy/ui/icon.gd")
const Medallion = preload("res://academy/ui/medallion.gd")
const RoundButton = preload("res://academy/ui/round_button.gd")

var vitals: Vitals
var chrome: Control
var medallions: Array = []
var caption: Label
var wand_button: Button
var wand_drawn := true
var current_slot := 0
var selected_spell := ""
var feedback_pill: PanelContainer
var feedback: Label
var casting: ProgressBar
var prompt: Button
var prompt_cap: Label
var prompt_action := ""
var tracker: PanelContainer
var tracker_column: VBoxContainer
var objective_marks: Array = []
var optional_marks: Array = []
var optional_toggle: Button
var optional_open := false
var tracker_stamp := "\u0001"
var enemy_box: VBoxContainer
var enemy_name: Label
var enemy_health: ProgressBar
var card: VBoxContainer
var card_title: Label
var card_note: Label
var card_tween: Tween
var toast_pill: PanelContainer
var toast_label: Label
var toast_time := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Kit.vignette())
	chrome = Control.new()
	chrome.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(chrome)
	vitals = Vitals.new()
	vitals.position = Vector2(28,22)
	chrome.add_child(vitals)
	_build_slots()
	_build_messages()
	_build_tracker()
	enemy_box = VBoxContainer.new()
	enemy_box.position = Vector2(480,48)
	enemy_box.size = Vector2(320,40)
	enemy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_box.add_theme_constant_override("separation",4)
	chrome.add_child(enemy_box)
	enemy_name = Kit.on_world(Kit.label("",18,Kit.TEXT,"title"))
	enemy_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemy_box.add_child(enemy_name)
	enemy_health = _bar(Kit.ROSE,8)
	enemy_box.add_child(enemy_health)
	enemy_box.hide()

func _bar(color: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0,height)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background",Kit.flat(Color(Kit.INK,0.8),height/2,Color(0,0,0,0.5),1))
	bar.add_theme_stylebox_override("fill",Kit.flat(color,height/2))
	return bar

func _build_slots() -> void:
	wand_button = RoundButton.new("wand","收起魔杖 · 空手探索")
	wand_button.position = Vector2(422,642)
	wand_button.pressed.connect(func():wand_toggled.emit())
	chrome.add_child(wand_button)
	for i in 4:
		var slot := Medallion.new(64)
		slot.position = Vector2(488+i*80,632)
		slot.pressed.connect(func():slot_selected.emit(i))
		chrome.add_child(slot)
		medallions.append(slot)
	caption = Kit.on_world(Kit.label("",13,Kit.GOLD))
	caption.size = Vector2(160,20)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chrome.add_child(caption)
	var actions := HBoxContainer.new()
	actions.position = Vector2(1104,642)
	actions.add_theme_constant_override("separation",8)
	chrome.add_child(actions)
	for action in [["quill","魔咒研究",research_requested],["book","魔典",grimoire_requested],["menu","学院手札",menu_requested]]:
		var button := RoundButton.new(action[0],action[1])
		var sig: Signal = action[2]
		button.pressed.connect(func():sig.emit())
		actions.add_child(button)

func _pill(pad_x := 16.0, pad_y := 7.0) -> PanelContainer:
	var pill := PanelContainer.new()
	var box := Kit.flat(Color(Kit.INK,0.84),18,Color(Kit.LINE,0.35),1)
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	pill.add_theme_stylebox_override("panel",box)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pill

func _centred(y: float, height: float, parent: Control = null) -> CenterContainer:
	var holder := CenterContainer.new()
	holder.position = Vector2(0,y)
	holder.size = Vector2(1280,height)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent != null else chrome).add_child(holder)
	return holder

func _build_messages() -> void:
	var prompt_holder := _centred(516,40)
	prompt = Button.new()
	prompt.focus_mode = Control.FOCUS_NONE
	prompt.custom_minimum_size = Vector2(0,38)
	for state in ["normal","hover","pressed","focus"]:
		var box := Kit.flat(Color(Kit.INK_HOVER if state == "hover" else Kit.INK,0.88),19,Kit.GOLD if state == "hover" else Color(Kit.LINE,0.5),1)
		box.content_margin_left = 14
		box.content_margin_right = 18
		prompt.add_theme_stylebox_override(state,box)
	prompt.add_theme_font_size_override("font_size",15)
	prompt.pressed.connect(func():interact_requested.emit())
	prompt_holder.add_child(prompt)
	prompt_cap = Kit.keycap(Preferences.bindings.interact)
	prompt_cap.position = Vector2(12,8)
	prompt.add_child(prompt_cap)
	prompt.hide()
	var cast_holder := _centred(572,48)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation",4)
	cast_holder.add_child(stack)
	feedback_pill = _pill()
	stack.add_child(feedback_pill)
	feedback = Kit.label("",15)
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback_pill.add_child(feedback)
	casting = _bar(Kit.TEAL,4)
	casting.custom_minimum_size = Vector2(200,4)
	stack.add_child(casting)
	feedback_pill.hide()
	casting.hide()
	var toast_holder := _centred(6,36,self)
	toast_pill = _pill(20,8)
	toast_holder.add_child(toast_pill)
	toast_label = Kit.label("",15)
	toast_pill.add_child(toast_label)
	toast_pill.hide()
	card = VBoxContainer.new()
	card.position = Vector2(340,150)
	card.size = Vector2(600,90)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_constant_override("separation",8)
	chrome.add_child(card)
	card_title = Kit.on_world(Kit.label("",38,Kit.TEXT,"title"))
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(card_title)
	var line := TextureRect.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0,0.5,1])
	gradient.colors = PackedColorArray([Color(Kit.GOLD,0),Kit.GOLD,Color(Kit.GOLD,0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 2
	line.texture = texture
	line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	line.custom_minimum_size = Vector2(360,2)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(line)
	card_note = Kit.on_world(Kit.label("",15,Kit.GOLD))
	card_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(card_note)
	card.modulate.a = 0

func _build_tracker() -> void:
	tracker = PanelContainer.new()
	tracker.name = "CourseTracker"
	tracker.position = Vector2(972,24)
	tracker.custom_minimum_size = Vector2(308,0)
	var backing := Kit.flat(Color(Kit.INK,0.6),0)
	backing.corner_radius_top_left = 12
	backing.corner_radius_bottom_left = 12
	backing.content_margin_left = 20
	backing.content_margin_right = 24
	backing.content_margin_top = 10
	backing.content_margin_bottom = 12
	tracker.add_theme_stylebox_override("panel",backing)
	tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chrome.add_child(tracker)
	tracker_column = VBoxContainer.new()
	tracker_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tracker_column.add_theme_constant_override("separation",6)
	tracker.add_child(tracker_column)

## title: place or course name; objectives/optional: [{text, state}] with state in
## "open", "done", "failed". Rows are rebuilt only when the wording changes.
func show_tracker(title: String, objectives: Array, optional: Array) -> void:
	var stamp := title+str(objectives.map(func(o):return o.text))+str(optional.map(func(o):return o.text))+str(optional_open)
	if stamp != tracker_stamp:
		tracker_stamp = stamp
		for child in tracker_column.get_children():
			tracker_column.remove_child(child)
			child.queue_free()
		objective_marks.clear()
		optional_marks.clear()
		optional_toggle = null
		tracker_column.add_child(Kit.on_world(Kit.label(title,21,Kit.GOLD,"title")))
		if not objectives.is_empty():tracker_column.add_child(Kit.rule(Color(Kit.LINE,0.5)))
		for objective in objectives:objective_marks.append(_task(objective.text))
		if not optional.is_empty():
			optional_toggle = Button.new()
			optional_toggle.focus_mode = Control.FOCUS_NONE
			optional_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
			optional_toggle.add_theme_font_size_override("font_size",15)
			optional_toggle.add_theme_color_override("font_color",Kit.MUTED)
			for state in ["normal","hover","pressed","focus"]:
				var box := StyleBoxEmpty.new()
				box.content_margin_left = 24
				box.content_margin_top = 2
				box.content_margin_bottom = 2
				optional_toggle.add_theme_stylebox_override(state,box)
			Kit.on_world(optional_toggle)
			optional_toggle.pressed.connect(func():optional_open = not optional_open)
			tracker_column.add_child(optional_toggle)
			if optional_open:
				for item in optional:optional_marks.append(_task(item.text))
	for i in objective_marks.size():_mark(objective_marks[i],objectives[i].state)
	var earned := 0
	for i in optional.size():
		if optional[i].state == "done":earned += 1
		if i < optional_marks.size():_mark(optional_marks[i],optional[i].state)
	if optional_toggle != null:optional_toggle.text = "可选印记 %d / %d   %s"%[earned,optional.size(),"收起" if optional_open else "展开"]

func _task(text: String) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",10)
	tracker_column.add_child(row)
	var mark := Icon.new("diamond",14,Kit.MUTED)
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mark.custom_minimum_size = Vector2(14,22)
	row.add_child(mark)
	var label := Kit.on_world(Kit.label(text,15))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(226,0)
	row.add_child(label)
	return mark

func _mark(mark: Control, state: String) -> void:
	var shape := "close" if state == "failed" else "diamond"
	if mark.shape != shape:
		mark.shape = shape
		mark.queue_redraw()
	if state == "done" and not mark.filled and mark.is_inside_tree():
		# A finished objective answers with a small pop.
		mark.pivot_offset = mark.size/2
		mark.scale = Vector2.ONE*2.2
		mark.create_tween().tween_property(mark,"scale",Vector2.ONE,0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	mark.filled = state == "done"
	mark.tint = Kit.GOLD if state == "done" else Kit.ROSE if state == "failed" else Kit.MUTED

func show_slots(slots: Array, selected: int, drawn: bool) -> void:
	current_slot = selected
	wand_drawn = drawn
	selected_spell = slots[selected]
	for i in medallions.size():
		var spell: String = slots[i]
		var parsed := SpellParser.parse(spell)
		medallions[i].set_spell(spell if parsed.ok else "")
		medallions[i].active = i == selected
		medallions[i].dimmed = not drawn
		medallions[i].tooltip_text = "%s\n%s"%[spell,Magic.translate(parsed.ast)] if parsed.ok else "空记忆槽 · 在魔咒研究中记忆咒语"
	wand_button.set_shape("wand" if drawn else "hand")
	wand_button.tooltip_text = "收起魔杖 · 空手探索" if drawn else "取出魔杖"
	caption.text = Kit.short_name(selected_spell) if drawn and not medallions[selected].seal.spell.is_empty() else "空手" if not drawn else ""
	caption.position = Vector2(488+selected*80+32-80,697)

func show_prompt(text: String) -> void:
	prompt.visible = not text.is_empty()
	if text.is_empty() or text == prompt_action:return
	prompt_action = text
	prompt_cap.text = Kit.key_text(Preferences.bindings.interact)
	prompt.text = text
	prompt.get_theme_stylebox("normal").content_margin_left = 22+prompt_cap.get_minimum_size().x
	for state in ["hover","pressed","focus"]:prompt.get_theme_stylebox(state).content_margin_left = 22+prompt_cap.get_minimum_size().x
	prompt.update_minimum_size()

func show_enemy(enemy) -> void:
	enemy_box.visible = enemy != null
	if enemy == null:return
	enemy_name.text = enemy.display_name
	enemy_health.max_value = enemy.max_hp
	enemy_health.value = enemy.hp

func show_feedback(player: Wizard, plan: Dictionary, parsed: Dictionary) -> void:
	if player.hp < vitals.hp-0.5:vitals.hit()
	vitals.hp = player.hp
	vitals.max_hp = player.max_hp
	vitals.mana = player.mana
	vitals.max_mana = player.max_mana
	vitals.cost = plan.get("cost",0.0) if wand_drawn and plan.get("ok",false) else 0.0
	vitals.tooltip_text = "生命 %d / %d\n法力 %d / %d"%[ceili(player.hp),int(player.max_hp),floori(player.mana),int(player.max_mana)]
	vitals.queue_redraw()
	if parsed.get("ok",false):
		medallions[current_slot].tooltip_text = selected_spell+"\n"+Magic.translate(parsed.ast)+("\n法力消耗 %.1f"%plan.cost if plan.has("cost") else "")
	var chanting: bool = not player.chant.is_empty()
	casting.visible = chanting
	var message := ""
	var color := Kit.ROSE
	if chanting:
		casting.value = 100.0*player.chant.t/player.chant.total
		message = player.chant.text
		color = Kit.TEAL
	elif wand_drawn and not parsed.get("empty",true):
		if not parsed.ok:message = parsed.errors[0].msg if not parsed.errors.is_empty() else "咒语尚未写完"
		elif not plan.is_empty():
			message = Magic.preview_warning(plan)
			if message.is_empty() and player.mana < plan.get("cost",0):message = "法力不足 · 需要 %.1f"%plan.get("cost",0)
			if message.is_empty() and not plan.get("advice","").is_empty():message=plan.advice;color=Kit.GOLD
	feedback_pill.visible = not message.is_empty()
	if feedback.text != message:
		feedback.text = message
		feedback.add_theme_font_override("font",Kit.font("rune" if chanting else "body"))
		feedback.add_theme_font_size_override("font_size",18 if chanting else 15)
	feedback.add_theme_color_override("font_color",color)

func announce(title: String, note := "") -> void:
	card_title.text = title
	card_note.text = note
	card_note.visible = not note.is_empty()
	if card_tween != null:card_tween.kill()
	card.modulate.a = 0
	card_tween = create_tween()
	card_tween.tween_property(card,"modulate:a",1.0,0.45)
	card_tween.tween_interval(2.4)
	card_tween.tween_property(card,"modulate:a",0.0,0.9)

func toast(text: String) -> void:
	toast_label.text = text
	toast_time = clampf(text.length()*0.12,3.0,7.0)
	toast_pill.modulate.a = 1
	toast_pill.show()

func _process(delta: float) -> void:
	if toast_time <= 0:return
	toast_time -= delta
	toast_pill.modulate.a = clampf(toast_time/0.4,0,1)
	if toast_time <= 0:toast_pill.hide()

## Five hearts of twenty points each and a focus bar; the equipped spell's cost is
## shown as the pale tail of the bar before it is spent.
class Vitals extends Control:
	const Kit = preload("res://academy/ui/ui_kit.gd")
	var hp := 100.0
	var max_hp := 100.0
	var mana := 100.0
	var max_mana := 100.0
	var cost := 0.0
	var outline := PackedVector2Array()
	func _init() -> void:
		custom_minimum_size = Vector2(170,48)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_PASS
		for i in 33:
			var t := TAU*i/32.0
			outline.append(Vector2(16*pow(sin(t),3),-(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t))-2.5)/32.0)
	var shake := 0.0
	func hit() -> void:
		shake = 1.0
		create_tween().tween_property(self,"shake",0.0,0.35)
	func _process(_delta: float) -> void:
		if shake > 0 or hp <= max_hp*0.25:queue_redraw()
	func _draw() -> void:
		var hearts := ceili(max_hp/20.0)
		var time := Time.get_ticks_msec()/1000.0
		# The last heart beats when life is low; a hit rattles the row.
		var beat := 1.0+0.12*absf(sin(time*5.0)) if hp <= max_hp*0.25 else 1.0
		for i in hearts:
			var centre := Vector2(13+i*27,13)+Vector2(sin(time*70.0+i*1.7),cos(time*63.0+i))*3.0*shake
			var points := PackedVector2Array()
			for point in outline:points.append(centre+point*24.0*(beat if hp > i*20.0 else 1.0))
			draw_polyline(points,Color(0,0,0,0.6),5.0,true)
			draw_colored_polygon(points,Color(Kit.INK,0.9))
			var part := clampf((hp-i*20.0)/20.0,0,1)
			if part >= 1.0:draw_colored_polygon(points,Kit.ROSE.lerp(Color.WHITE,shake*0.6))
			elif part > 0.0:
				var left := centre.x-12
				var clip := PackedVector2Array([Vector2(left,0),Vector2(left+24*part,0),Vector2(left+24*part,28),Vector2(left,28)])
				for piece in Geometry2D.intersect_polygons(points,clip):draw_colored_polygon(piece,Kit.ROSE)
			draw_polyline(points,Color(1,0.85,0.85,0.35),1.0,true)
		var bar := Rect2(4,34,128,7)
		draw_style_box(Kit.flat(Color(Kit.INK,0.85),4,Color(0,0,0,0.5),1),bar.grow(1))
		var short := cost > mana
		var fill := bar.size.x*clampf(mana/max_mana,0,1)
		if fill > 1:draw_style_box(Kit.flat(Kit.TEAL,3),Rect2(bar.position,Vector2(fill,bar.size.y)))
		if cost > 0 and not short:
			var spend := bar.size.x*cost/max_mana
			draw_rect(Rect2(bar.position.x+fill-spend,bar.position.y,spend,bar.size.y),Color(1,1,1,0.55))
		elif short:
			draw_style_box(Kit.flat(Color.TRANSPARENT,4,Kit.ROSE,1),bar.grow(2))
