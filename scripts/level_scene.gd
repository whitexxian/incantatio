class_name LevelScene
extends Node
## One playable room: world + composer + HUD + flow (intro → play → result).

signal exit_to_map
signal goto_level(id)

const AdventureHud = preload("res://scripts/ui/adventure_hud.gd")
const CourseArchive = preload("res://scripts/ui/course_archive.gd")
const SpellPreview = preload("res://scripts/ui/spell_preview.gd")

enum Interaction { NONE, MENTOR, STUDY, PRACTICE, EXIT }

var level_id := ""
var lv: Dictionary = {}
var world: World
var composer: SpellComposer
var hud: Hud
var overlay: SpellPreview
var ui: CanvasLayer
var ai: DuelAI
var grimoire: Grimoire
var known := {}
var active := false
var finished := false
var hint_i := 0
var stats := {"casts": [], "destroyed": [], "time": 0.0, "mana": 0.0}
var preview: Dictionary = {}
var obj_ok_t := 0.0
var log_lines: Array = []
var toast_t := 0.0
var modal: Control
var scripted := false
var adventure_hud: AdventureHud
var equipped_spell := ""
var equipped_parse: Dictionary = {}
var slot_index := 0
var wand_drawn := true
var aim_screen := Vector2.INF
var next_course := ""
var next_title := ""
var saw_practice_lift := false
var hall: Node2D
var guide: AnimatedSprite2D
var lab_drawer: PanelContainer
var lab_toggle: Button


func start(id: String) -> void:
	level_id = id
	lv = Levels.get_level(id)
	var order := Levels.order()
	var course_index := order.find(id)
	if course_index >= 0 and course_index + 1 < order.size():
		next_course = order[course_index + 1]
		next_title = Levels.get_level(next_course)["title"]
	known = Game.lab_words() if id == "lab" else Game.known_words_for(id)
	world = World.new()
	add_child(world)
	world.build(lv)
	guide = preload("res://scripts/ui/guide_arrow.gd").new()
	world.add_child(guide)
	world.object_destroyed.connect(_on_destroyed)
	world.wizard_died.connect(_on_wizard_died)
	overlay = SpellPreview.new()
	overlay.scene = self
	world.add_child(overlay)
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.theme = Game.theme
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	hud = Hud.new()
	hud.scene = self
	root.add_child(hud)
	composer = SpellComposer.new()
	root.add_child(composer)
	composer.setup(known, lv.get("ban", []))
	composer.spell_changed.connect(_refresh_preview)
	composer.request_grimoire.connect(toggle_grimoire)
	composer.request_hint.connect(show_hint)
	composer.hide()
	composer.request_close.connect(_open_research.bind(false))
	composer.slot_saved.connect(_equip_slot)
	adventure_hud = AdventureHud.new()
	adventure_hud.slot_selected.connect(_equip_slot)
	adventure_hud.research_requested.connect(_open_research.bind(true))
	adventure_hud.wand_toggled.connect(_toggle_wand)
	adventure_hud.grimoire_requested.connect(toggle_grimoire)
	adventure_hud.menu_requested.connect(open_menu)
	adventure_hud.hide()
	root.add_child(adventure_hud)
	get_window().mouse_exited.connect(_clear_aim)
	_equip_slot(Game.equipped_slot)
	grimoire = Grimoire.new()
	grimoire.visible = false
	grimoire.closed.connect(toggle_grimoire)
	root.add_child(grimoire)
	modal = Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(modal)
	var p := world.player
	p.cast_finished.connect(_on_player_cast)
	p.cast_failed.connect(func(_w, m):
		_log("[color=#ff9a80]%s[/color]" % m)
		_toast(m))
	if lv.get("mode", "") != "duel":
		p.invincible = true
		p.mana_regen = 30.0
	else:
		p.mana_regen = 9.0
	if world.enemy != null:
		var e := world.enemy
		e.cast_finished.connect(_on_enemy_cast)
		if lv.get("mode", "") == "duel":
			ai = DuelAI.new()
			add_child(ai)
			ai.setup(world, e, p, lv.get("ai_tier", 1))
		else:
			e.invincible = true
			e.display_name = "训练假人"
	if level_id == "lab":
		_build_lab_tools(root)
	var intro: Array = lv.get("intro", [])
	if intro.is_empty():
		_begin()
	else:
		_show_dialog(lv.get("prof", lv.get("title", "")), intro, 0)


func _begin() -> void:
	get_tree().paused = false
	active = true
	adventure_hud.show()
	if ai != null:
		ai.active = true
	if level_id == "lab":
		_toast("实验工具可召唤物体；魔法规则与课堂相同。")


# ------------------------------------------------------------------ input
func _input(ev: InputEvent) -> void:
	if adventure_hud != null and ev is InputEventMouse:
		aim_screen = ev.position


func _clear_aim() -> void:
	aim_screen = Vector2.INF


func _aim_point() -> Vector2:
	if adventure_hud == null:
		return Vector2.INF
	if not composer.visible and not world.player.chant.is_empty():
		return world.player.chant["hic"]
	if not aim_screen.is_finite() or (composer.visible and aim_screen.y >= composer.position.y):
		return Vector2.INF
	return world.get_global_transform_with_canvas().affine_inverse() * aim_screen


func _unhandled_input(ev: InputEvent) -> void:
	if hall!=null:
		_hall_ui_input(ev)
		return
	if finished and not active:return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if Preferences.matches(ev,"research") and active:_open_research(not composer.visible)
		elif Preferences.matches(ev,"jump") and active and not _is_researching():world.player.jump_buffer=0.13
		elif Preferences.matches(ev,"grimoire"):toggle_grimoire()
		elif Preferences.matches(ev,"hint"):show_hint()
		elif Preferences.matches(ev,"interact") and active and not _is_researching():_interact()
		elif Preferences.matches(ev,"menu"):
			if composer.visible:_open_research(false)
			else:open_menu()
		elif Preferences.matches(ev,"restart"):goto_level.emit(level_id)
		elif Preferences.matches(ev,"holster") and active and not composer.visible:_toggle_wand()
		elif composer.visible and Preferences.slot_for(ev,"remember")>=0:composer.save_slot(Preferences.slot_for(ev,"remember"))
		elif Preferences.slot_for(ev)>=0:
			if composer.visible:composer.select_slot(Preferences.slot_for(ev))
			elif active:_equip_slot(Preferences.slot_for(ev))
		else:
			if not Preferences.matches(ev,"cast"):return
		get_viewport().set_input_as_handled()
	if Preferences.matches(ev,"cast") and active and not composer.visible:
		var point: Vector2 = world.get_global_transform_with_canvas().affine_inverse()*ev.position if ev is InputEventMouseButton else _aim_point()
		if Rect2(0,0,World.W,World.H).has_point(point):_cast_at(point)
		get_viewport().set_input_as_handled()

func _hall_ui_input(ev: InputEvent) -> void:
	if not ev is InputEventKey or not ev.pressed or ev.echo:return
	if Preferences.matches(ev,"research"):_open_research(not composer.visible)
	elif Preferences.matches(ev,"grimoire"):toggle_grimoire()
	elif Preferences.matches(ev,"holster") and not composer.visible:_toggle_wand()
	elif Preferences.matches(ev,"menu"):
		if composer.visible:_open_research(false)
		else:open_menu()
	elif composer.visible and Preferences.slot_for(ev,"remember")>=0:composer.save_slot(Preferences.slot_for(ev,"remember"))
	elif Preferences.slot_for(ev)>=0:
		if composer.visible:composer.select_slot(Preferences.slot_for(ev))
		else:_equip_slot(Preferences.slot_for(ev))
	else:return
	get_viewport().set_input_as_handled()


func _is_researching() -> bool:
	return composer.visible


func _open_research(open: bool) -> void:
	if (not active and hall == null) or composer.visible == open:
		return
	composer.visible = open
	adventure_hud.visible = not open
	if open:
		composer.select_slot(slot_index)
		if composer.get_text().is_empty() and not equipped_spell.is_empty():
			composer.set_text(equipped_spell)
		composer.focus()
	else:
		composer.line.release_focus()
		Engine.time_scale = 1.0
	_refresh_preview()


func _equip_slot(index: int) -> void:
	if finished and not active and hall == null:
		return
	slot_index = index
	wand_drawn = true
	Game.equipped_slot = index
	equipped_spell = Game.save["slots"][index]
	equipped_parse = SpellParser.parse(equipped_spell, known, lv.get("ban", []))
	adventure_hud.show_slots(Game.save["slots"], index)
	adventure_hud.set_wand(true,index)
	_refresh_preview()


func _toggle_wand() -> void:
	wand_drawn = not wand_drawn
	adventure_hud.set_wand(wand_drawn,slot_index)
	_refresh_preview()
	Sfx.play("ui")


func _cast_at(pt: Vector2) -> void:
	if not wand_drawn:return
	var parsed := equipped_parse
	if parsed.is_empty() or parsed["empty"]:
		_toast("此记忆槽为空，请打开研究并装备咒语。")
		return
	if not parsed["ok"]:
		Sfx.play("error")
		var msg: String = parsed["errors"][0]["msg"] if not parsed["errors"].is_empty() else ("咒语还不完整：缺少" + parsed["expect"])
		world.fx.text(world.player.global_position + Vector2(0, -60), msg, Color(1, 0.6, 0.5))
		_toast(msg)
		return
	var err := world.player.begin_cast(equipped_spell, parsed, pt)
	if err != "":
		Sfx.play("error")
		world.fx.text(world.player.global_position + Vector2(0, -60), err, Color(1, 0.6, 0.5))
		_toast(err)


func toggle_grimoire() -> void:
	if grimoire.visible:
		grimoire.visible = false
		get_tree().paused = false
		if composer.visible:
			composer.focus()
	else:
		if composer.is_typing():
			composer.line.release_focus()
		grimoire.open(known)
		get_tree().paused = true


func show_hint() -> void:
	var hints: Array = lv.get("hints", [])
	if hints.is_empty():
		return
	_toast("提示：" + hints[hint_i % hints.size()])
	hint_i += 1


func _toast(s: String) -> void:
	hud.toast = s
	toast_t = 7.0


func _near(point: Vector2) -> bool:
	return world.player.global_position.distance_to(point) <= 78.0


func _available_interaction() -> Interaction:
	if not active or _is_researching():
		return Interaction.NONE
	if world.archivist != null:
		if _near(world.archivist.global_position):
			return Interaction.MENTOR
		if _near(world.study_desk.global_position):
			return Interaction.STUDY
		if _near(world.practice_origin.global_position):
			return Interaction.PRACTICE
		if _near(world.mezzanine_door.global_position):
			return Interaction.EXIT
		return Interaction.NONE
	return Interaction.EXIT if finished and _near(world.course_exit) else Interaction.NONE


func _interaction_prompt() -> String:
	match _available_interaction():
		Interaction.MENTOR: return "与奥蕾莉亚教授交谈"
		Interaction.STUDY: return "阅读桌上的讲义"
		Interaction.PRACTICE: return "查看练习台"
		Interaction.EXIT:
			if not finished:
				return "查看出口"
			return "返回学院" if next_course.is_empty() else "下一课 · " + next_title
	return ""


func _interact() -> bool:
	match _available_interaction():
		Interaction.MENTOR:
			var words := "把那本书送到书架前的归还区，放稳就算完成。"
			if finished:words = "先让书悬浮，再移动它。去东侧夹层试试同样的思路。" if seal_ok("used_verb:leva") else "这一句牵引很准。去东侧夹层，学习 arca、ego 和 super。"
			_show_dialog("奥蕾莉亚教授",[words],0,false)
		Interaction.STUDY:
			_toast("讲义：liber 选最近的书。hic 指向光标，可选物体，也可指定去处。")
		Interaction.PRACTICE:
			if world.practice_stone.global_position.distance_to(world.practice_origin.global_position) > 18.0:
				_toast("练习用镇纸已归位。" if world.reset_practice_stone() else "练习台被占了，清出空位后再试。")
			elif saw_practice_lift:
				_toast("比较一下：同样的 leva hic，推动不了固定在石座上的镇纸。")
			else:
				_toast("练习：记忆 leva hic，对有铜边的镇纸施法，看看它与投影如何分开。")
		Interaction.EXIT:
			if not finished:
				_toast("夹层教室还未开放。先把书送回归还区。")
			elif next_course.is_empty():
				exit_to_map.emit()
			else:
				if world.archivist != null:
					_open_hall()
				else:
					goto_level.emit(next_course)
		Interaction.NONE:
			return false
	return true


func _open_hall() -> void:
	active = false
	world.hide()
	world.process_mode = Node.PROCESS_MODE_DISABLED
	# Keep the same HUD, memory slots and research controls across both maps.
	composer.hide()
	adventure_hud.show()
	adventure_hud.show_target("")
	adventure_hud.show_enemy(null)
	hall = load("res://scenes/academy/east_hall_%s.tscn" % Game.art_pack).instantiate()
	hall.returned.connect(_return_from_hall)
	hall.next_lesson.connect(func(): goto_level.emit(next_course))
	add_child(hall)
	hud.queue_redraw()


func _return_from_hall() -> void:
	if hall==null:return
	_open_research(false)
	hall.queue_free()
	hall = null
	world.process_mode = Node.PROCESS_MODE_INHERIT
	world.show()
	world.cam.make_current()
	ui.show()
	active = true


func _log(s: String) -> void:
	log_lines.append(s)
	if log_lines.size() > 4:
		log_lines.pop_front()
	hud.log_text = "\n".join(log_lines)


# ------------------------------------------------------------------ loop
func _physics_process(delta: float) -> void:
	if hall != null:
		return
	_update_guide()
	var p := world.player
	if not scripted:
		p.move_input = Vector2.ZERO
		if active and not _is_researching():
			var left := Input.is_action_pressed("game_left")
			var right := Input.is_action_pressed("game_right")
			var up := Input.is_action_pressed("game_up")
			var down := Input.is_action_pressed("game_down")
			p.move_input = Vector2(float(right) - float(left), float(down) - float(up)).normalized()
	Engine.time_scale = 0.3 if (_is_researching() and active) else 1.0
	if not active or finished:
		return
	stats["time"] += delta
	_check_objectives(delta)

func _update_guide() -> void:
	if guide == null: return
	var destination := Vector2.ZERO
	var shown := active and not _is_researching()
	if finished:
		destination = world.mezzanine_door.global_position if world.archivist!=null else world.course_exit
	elif world.zones.has("Z"):
		destination = world.zones["Z"].get_center()
		for objective in lv.get("objectives",[]):
			if objective.get("type","")=="zone" and not objective.get("done",false):
				destination = world.zones[objective.zone].get_center()
				break
	elif world.has_door:
		destination = world.door.get_center()
	else:
		shown = false
	guide.point_at(destination,shown)


func _process(delta: float) -> void:
	if lab_toggle!=null:
		lab_toggle.visible = not composer.visible and not grimoire.visible and modal.get_child_count()==0
		if not lab_toggle.visible:lab_drawer.hide()
	if hall != null:
		adventure_hud.show_feedback(world.player, {}, equipped_parse)
		return
	toast_t -= delta
	if toast_t <= 0.0:
		hud.toast = ""
	_refresh_preview()
	var p := world.player
	if not composer.visible:
		adventure_hud.show_feedback(p, preview, equipped_parse)
		adventure_hud.show_enemy(world.enemy if lv.get("mode","")=="duel" else null)
	hud.queue_redraw()


func _refresh_preview() -> void:
	if composer == null or world == null:
		return
	preview = {}
	if not wand_drawn and not composer.visible:return
	if hall != null:
		composer.set_plan_feedback(-1.0, "", world.player.mana)
		return
	var parsed := composer.parsed
	if not composer.visible:
		parsed = equipped_parse
		if not world.player.chant.is_empty():
			parsed = world.player.chant["parsed"]
	var point := _aim_point()
	if parsed.get("ok", false) and world.player.alive and Rect2(0, 0, World.W, World.H).has_point(point):
		preview = Magic.plan(parsed["ast"], world, world.player, point)
	if not composer.visible:
		return
	if not preview.is_empty():
		composer.set_plan_feedback(preview["cost"] if preview["ok"] else -1.0, Magic.preview_warning(preview), world.player.mana)
	else:
		composer.set_plan_feedback(-1.0, "", world.player.mana)


func _check_objectives(delta: float) -> void:
	var objs: Array = lv.get("objectives", [])
	if objs.is_empty():
		return
	var all_ok := true
	for o in objs:
		o["done"] = _objective_done(o)
		if not o["done"]:
			all_ok = false
	if all_ok:
		obj_ok_t += delta
		if obj_ok_t > 0.5:
			_finish(true)
	else:
		obj_ok_t = 0.0


func _objective_done(o: Dictionary) -> bool:
	match o["type"]:
		"reach":
			return world.has_door and world.door.has_point(world.player.global_position)
		"zone":
			var mat: String = o.get("mat", "")
			var neg := mat.begins_with("!")
			mat = mat.trim_prefix("!")
			var zr: Rect2 = world.zones.get(o["zone"], Rect2())
			var n := 0
			for ob in world.objects:
				if not ob.alive or (o.has("kind") and ob.kind != o["kind"]):
					continue
				if mat != "" and ((ob.substance == mat) == neg):
					continue
				if zr.has_point(ob.global_position) and ob.linear_velocity.length() < 40.0 and ob.lev_time <= 0.0 and ob.glide_time <= 0.0 and absf(ob.height - world.ground_height(ob.global_position)) < 4.0:
					n += 1
			o["progress"] = n
			return n >= o["count"]
		"destroy":
			for ob in world.objects:
				if ob.alive and ob.kind == o["kind"]:
					return false
			return true
		"lit":
			for b in world.braziers:
				if not b["lit"]:
					return false
			return true
		"defeat":
			return world.enemy != null and not world.enemy.alive
	return false


# ------------------------------------------------------------------ events & stats
func _on_player_cast(_w, text: String, p: Dictionary) -> void:
	world.fx.spell_event(p, world.player)
	var ast: Dictionary = p["ast"]
	var tr := Magic.translate(ast)
	var isnew := Game.record_spell(text, tr)
	Game.save_game()
	var targets: Array = p["targets"]
	if world.practice_stone != null and not targets.is_empty() and targets.all(func(target):
		return target == world.practice_stone or target == world.mounted_stone):
		if not saw_practice_lift and world.practice_stone in targets and world.practice_stone.lev_time > 0.0:
			saw_practice_lift = true
			_toast("镇纸离地了。再对石座上的镇纸施法，比较两者的反应。")
		return
	if finished:
		return
	var kinds: Array = []
	var ego := false
	var foe := false
	for t in p["targets"]:
		kinds.append(t.kind)
		if t == world.player:
			ego = true
		if t == world.enemy:
			foe = true
	var preds: Array = []
	for d in ast["preds"]:
		preds.append(d["w"])
	stats["casts"].append({"text": text, "verb": ast["verb"], "words": SpellParser.tokenize(text), "preds": preds, "kinds": kinds, "ego": ego, "foe": foe})
	stats["mana"] += p["cost"]
	if isnew:
		_toast("新咒语已收录 · "+tr)
		Sfx.play("seal")
	if lv.get("mode", "") == "duel" or level_id == "lab":
		_log("[color=#8fd0ff]你[/color]：%s  [color=#a89880]%s[/color]" % [Grimoire.colorize(text), tr])


func _on_enemy_cast(w, text: String, p: Dictionary) -> void:
	world.fx.spell_event(p, w)
	_log("[color=#ff8a80]%s[/color]：%s  [color=#a89880]%s[/color]" % [w.display_name, Grimoire.colorize(text), Magic.translate(p["ast"])])


func _on_destroyed(o, _how) -> void:
	if not finished:
		stats["destroyed"].append({"kind": o.kind, "targeted": o.has_meta("player_targeted")})


func _on_wizard_died(w) -> void:
	if finished:
		return
	if w == world.player:
		_finish(false)


func seal_ok(check: String) -> bool:
	var parts := check.split(":")
	var key: String = parts[0]
	var arg: String = parts[1] if parts.size() > 1 else ""
	var casts: Array = stats["casts"]
	match key:
		"max_casts": return casts.size() <= int(arg)
		"used_verb": return casts.any(func(c): return c["verb"] == arg)
		"used_word": return casts.any(func(c): return arg in c["words"])
		"no_word": return not casts.any(func(c): return arg in c["words"])
		"used_pred": return casts.any(func(c): return arg in c["preds"])
		"used_pred_kind": return casts.any(func(c): return c["preds"].any(func(x): return Lex.pos_of(x) == "kind"))
		"no_target_kind": return not casts.any(func(c): return arg in c["kinds"])
		"no_target_ego": return not casts.any(func(c): return c["ego"])
		"target_ego": return casts.any(func(c): return c["ego"])
		"used_pred_on_foe": return casts.any(func(c): return c["verb"] == "muta" and c["foe"])
		"untargeted_destroy": return stats["destroyed"].any(func(d): return d["kind"] == arg and not d["targeted"])
		"no_destroy": return not stats["destroyed"].any(func(d): return d["kind"] == arg)
		"hp_above": return world.player.hp > float(arg)
	return false


func _finish(win: bool) -> void:
	if finished:
		return
	if composer.visible:
		_open_research(false)
	finished = true
	active = win
	Engine.time_scale = 1.0
	if ai != null:
		ai.active = false
	if composer.is_typing():
		composer.line.release_focus()
	if win:
		var earned: Array = []
		for s in lv.get("seals", []):
			if seal_ok(s["check"]):
				earned.append(s["check"])
		var used: Array[String] = []
		for cast in stats["casts"]:
			if not cast["text"] in used:
				used.append(cast["text"])
		Game.complete(level_id, earned, {"time": stats["time"], "casts": stats["casts"].size(), "mana": stats["mana"], "spells": used})
		world.player.invincible = true
		Sfx.play("win")
		if world.archivist != null:
			world.mezzanine_door.set_meta("unlocked", true)
			if world.mezzanine_door.hframes > 1:
				world.mezzanine_door.frame = 1
			elif world.mezzanine_door.has_meta("open_texture"):
				world.mezzanine_door.texture = world.mezzanine_door.get_meta("open_texture")
			_toast("第一课完成 · 可以继续练习，或去和奥蕾莉亚教授交谈。")
		else:
			_toast("课程完成 · 记录已收入课程档案")
		return
	Sfx.play("lose")
	await get_tree().create_timer(0.8).timeout
	_show_defeat()


# ------------------------------------------------------------------ panels
func _panel(pos: Vector2, sz: Vector2) -> PanelContainer:
	for c in modal.get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(dim)
	var pc := PanelContainer.new()
	pc.position = pos
	pc.size = sz
	modal.add_child(pc)
	return pc


func _clear_modal() -> void:
	for c in modal.get_children():
		c.queue_free()


func _show_dialog(who: String, lines: Array, i: int, intro := true) -> void:
	active = false
	get_tree().paused = true
	adventure_hud.hide()
	var pc := _panel(Vector2(176,408),Vector2(928,264))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",14)
	vb.add_child(header)
	var portrait := TextureRect.new()
	var region := AtlasTexture.new()
	region.atlas = preload("res://assets/characters/mentor.png")
	region.region = Rect2(6,1,24,24)
	portrait.texture = region
	portrait.custom_minimum_size = Vector2(48,48)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	header.add_child(portrait)
	var head := Label.new()
	head.text = who
	head.add_theme_font_override("font", Game.font_title)
	head.add_theme_font_size_override("font_size", 24)
	head.add_theme_color_override("font_color", Game.GOLD.lightened(0.15))
	header.add_child(head)
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.custom_minimum_size = Vector2(896,80)
	body.add_theme_font_size_override("normal_font_size", 18)
	body.add_theme_font_override("italics_font", Game.font_rune)
	body.text = _colorize_words(lines[i])
	vb.add_child(body)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(hb)
	var pg := Label.new()
	pg.text = "%d / %d    " % [i + 1, lines.size()]
	pg.add_theme_color_override("font_color", Color(0.6, 0.55, 0.5))
	hb.add_child(pg)
	if i == 0 and lines.size() > 1:
		var skip := Button.new()
		skip.text = "跳过"
		skip.pressed.connect(_skip_intro)
		hb.add_child(skip)
	var nx := Button.new()
	nx.text = "继续" if i < lines.size()-1 else "开始" if intro else "结束对话"
	nx.pressed.connect(func():
		Sfx.play("ui")
		if i < lines.size() - 1:
			_show_dialog(who,lines,i+1,intro)
		else:
			_clear_modal()
			_begin())
	hb.add_child(nx)
	nx.grab_focus()


func _colorize_words(s: String) -> String:
	var out := ""
	var word := ""
	for ch in s + " ":
		var c: String = ch
		if (c >= "a" and c <= "z"):
			word += c
		else:
			if word != "":
				out += Grimoire.w(word) if Lex.WORDS.has(word) and word.length() > 1 else word
				word = ""
			out += c
	return out.strip_edges()


func open_menu() -> void:
	if (not active and hall == null) or grimoire.visible:
		if grimoire.visible:
			toggle_grimoire()
		return
	if composer.is_typing():
		composer.line.release_focus()
		return
	get_tree().paused = true
	var pc := _panel(Vector2(464,132),Vector2(352,456))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)
	var t := Label.new()
	t.text = "暂停"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", Game.font_title)
	t.add_theme_font_size_override("font_size", 28)
	vb.add_child(t)
	var items := [["继续", _menu_continue], ["课程档案", _open_course_archive], ["查看提示", _menu_hint], ["魔典", _menu_grimoire],
		["重新开始", _menu_restart], ["设置",_open_settings], ["返回学院", _menu_back]]
	for it in items:
		var b := Button.new()
		b.text = it[0]
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(it[1])
		vb.add_child(b)


func _open_settings() -> void:
	var settings := preload("res://scripts/ui/settings.gd").new()
	settings.closed.connect(settings.queue_free)
	modal.add_child(settings)


func _open_course_archive() -> void:
	_clear_modal()
	var archive := CourseArchive.new()
	archive.current_course = level_id
	archive.closed.connect(_menu_continue)
	modal.add_child(archive)


func _menu_hint() -> void:
	_menu_continue()
	show_hint()


func _skip_intro() -> void:
	_clear_modal()
	_begin()


func _menu_continue() -> void:
	_clear_modal()
	get_tree().paused = false


func _menu_restart() -> void:
	get_tree().paused = false
	goto_level.emit(level_id)


func _menu_grimoire() -> void:
	_clear_modal()
	get_tree().paused = false
	toggle_grimoire()


func _menu_back() -> void:
	get_tree().paused = false
	exit_to_map.emit()


func _show_defeat() -> void:
	var pc := _panel(Vector2(410, 240), Vector2(460, 240))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pc.add_child(vb)
	var t := Label.new()
	t.text = "决斗落败"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", Game.font_title)
	t.add_theme_font_size_override("font_size", 40)
	t.add_theme_color_override("font_color", Color(1, 0.5, 0.45))
	vb.add_child(t)
	var info := RichTextLabel.new()
	info.bbcode_enabled = true
	info.fit_content = true
	info.text = "[center]你可以再战，或回学院准备咒语。[/center]"
	vb.add_child(info)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var again := Button.new()
	again.text = "再战"
	again.pressed.connect(func(): goto_level.emit(level_id))
	hb.add_child(again)
	var back := Button.new()
	back.text = "返回学院"
	back.pressed.connect(func(): exit_to_map.emit())
	hb.add_child(back)


func _build_lab_tools(root: Control) -> void:
	lab_toggle = Button.new()
	lab_toggle.text = "实验工具"
	lab_toggle.position = Vector2(24,120)
	lab_toggle.size = Vector2(164,48)
	lab_toggle.focus_mode = Control.FOCUS_NONE
	root.add_child(lab_toggle)
	lab_drawer = PanelContainer.new()
	lab_drawer.position = Vector2(24,176)
	lab_drawer.size = Vector2(252,412)
	lab_drawer.add_theme_stylebox_override("panel",preload("res://scripts/ui/academy_ui.gd").skin("book_frame",14))
	lab_drawer.hide()
	root.add_child(lab_drawer)
	lab_toggle.pressed.connect(func():lab_drawer.visible=not lab_drawer.visible)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation",4)
	lab_drawer.add_child(vb)
	var items := [["纸书", "liber", "charta"], ["木箱", "arca", "lignum"], ["石球", "sphaera", "lapis"], ["铁球", "sphaera", "ferrum"],
		["冰箱", "arca", "glacies"], ["铁箱", "arca", "ferrum"], ["长明灯", "lucerna", "ferrum"]]
	for it in items:
		var b := Button.new()
		b.text = it[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(220,36)
		b.add_theme_font_size_override("font_size", 16)
		var k: String = it[1]
		var m: String = it[2]
		b.pressed.connect(func():
			var p := world.player
			var pos := p.global_position + p.heading * 62.0
			if world.point_blocked(pos, Vector2(19, 19)):
				pos = p.global_position - p.heading * 62.0
			if world.point_blocked(pos, Vector2(19, 19)):
				_toast("那里没有容纳造物的空间")
				return
			var o := world.spawn_object(k, m, pos)
			world.fx.burst(o.global_position, Color(0.6, 1, 0.8), 16, 100.0, 0.0))
		vb.add_child(b)
	var clr := Button.new()
	clr.text = "清场"
	clr.focus_mode = Control.FOCUS_NONE
	clr.custom_minimum_size = Vector2(220,36)
	clr.add_theme_font_size_override("font_size", 16)
	clr.pressed.connect(func():
		for o in world.objects.duplicate():
			if not o.anchored and o.kind != "funis":
				world.destroy_object(o, "dissolve"))
	vb.add_child(clr)
	var rs := Button.new()
	rs.text = "重置房间"
	rs.focus_mode = Control.FOCUS_NONE
	rs.custom_minimum_size = Vector2(220,36)
	rs.add_theme_font_size_override("font_size", 16)
	rs.pressed.connect(func(): goto_level.emit(level_id))
	vb.add_child(rs)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# ==================================================================
class Hud:
	extends Control
	var scene
	var toast := ""
	var log_text := ""
	var quest: PanelContainer
	var objective_rows: Array = []
	var seal_rows: Array = []
	const UI = preload("res://scripts/ui/academy_ui.gd")
	const TASK_FONT_SIZE := 16
	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		quest = PanelContainer.new()
		quest.name = "QuestPanel"
		quest.position = Vector2(876,104 if scene.lv.get("mode","")=="duel" else 8)
		quest.custom_minimum_size = Vector2(380,0)
		quest.add_theme_stylebox_override("panel",UI.skin("panel",16))
		quest.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(quest)
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = 348
		column.add_theme_constant_override("separation",6)
		quest.add_child(column)
		var title := Label.new()
		title.text = scene.lv.title
		title.add_theme_font_override("font",Game.font_title)
		title.add_theme_font_size_override("font_size",20)
		title.add_theme_color_override("font_color",Game.GOLD)
		column.add_child(title)
		for objective in scene.lv.get("objectives",[]):objective_rows.append(_row(column,objective.text))
		for seal in scene.lv.get("seals",[]):seal_rows.append(_row(column,"可选 · "+seal.text))
	func _row(parent: Node,text: String) -> Dictionary:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",8)
		parent.add_child(row)
		var mark := TextureRect.new()
		mark.texture = UI.icon("box_empty")
		mark.custom_minimum_size = Vector2(32,32)
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(mark)
		var label := Label.new()
		label.text = text
		label.custom_minimum_size = Vector2(308,32)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",TASK_FONT_SIZE)
		row.add_child(label)
		return {"mark":mark,"label":label}
	func _process(_delta: float) -> void:
		quest.visible = scene.hall==null and not scene.composer.visible and not scene.grimoire.visible and scene.modal.get_child_count()==0
		for i in objective_rows.size():
			var done: bool = scene.lv.objectives[i].get("done",false)
			objective_rows[i].mark.texture = UI.icon("box_yes" if done else "box_empty")
		for i in seal_rows.size():
			var seal: Dictionary = scene.lv.seals[i]
			var passed: bool = seal.check in Game.seals_of(scene.level_id) if scene.finished else scene.seal_ok(seal.check)
			var conservative: bool = seal.check.begins_with("no_") or seal.check.begins_with("max_") or seal.check.begins_with("hp_")
			var icon := "box_yes" if passed and (scene.finished or not conservative) else "box_no" if not passed and (scene.finished or conservative) else "box_empty"
			seal_rows[i].mark.texture = UI.icon(icon)
	func _draw() -> void:
		if scene.hall!=null or scene.composer.visible or scene.grimoire.visible:return
		var font: Font = Game.font_ui
		var prompt: String = scene._interaction_prompt()
		if not prompt.is_empty():
			var width := minf(390,font.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+32)
			var panel := Rect2(24,652,width,48)
			draw_style_box(UI.frame(),panel)
			draw_string(font,panel.position+Vector2(16,30),prompt,HORIZONTAL_ALIGNMENT_LEFT,width-32,16,Color("#fff0cc"))
		if not toast.is_empty():
			var width := minf(960,font.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+40)
			var panel := Rect2(640-width/2,136,width,44)
			draw_style_box(UI.skin("hover",12),panel)
			draw_string(font,panel.position+Vector2(20,28),toast,HORIZONTAL_ALIGNMENT_LEFT,width-40,17,Game.TEXT)
