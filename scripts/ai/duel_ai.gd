class_name DuelAI
extends Node
## Opponent brain. It composes real sentences in the magic language and casts them through
## exactly the same parser / planner as the player, so every enemy spell is a lesson.

var me: Wizard
var foe: Wizard
var world: World
var tier := 1
var active := false
var think_t := 1.5
var move_dir := Vector2.ZERO
var move_t := 0.0
var last_text := ""
var combo_next := ""
var cooldown := {}
const COOLDOWNS := {"muta hostis in magnes": 12.0, "crea ferrum sphaera super hostis": 6.0, "muta hostis in ardens": 6.0, "leva hostis": 6.0, "muta hostis in gravis": 8.0}


func setup(w: World, m: Wizard, f: Wizard, t: int) -> void:
	world = w
	me = m
	foe = f
	tier = t
	me.mana_regen = [0.0, 7.0, 8.0, 8.5][tier]
	me.max_hp = [0.0, 80.0, 100.0, 120.0][tier]
	me.hp = me.max_hp


func _physics_process(delta: float) -> void:
	if not active or not me.alive or not foe.alive:
		me.move_input = Vector2.ZERO
		return
	_move(delta)
	for k in cooldown.keys():
		cooldown[k] -= delta
		if cooldown[k] <= 0.0:
			cooldown.erase(k)
	think_t -= delta
	if think_t <= 0.0 and me.chant.is_empty():
		think_t = [0.0, 1.9, 1.4, 1.0][tier] * randf_range(0.7, 1.3)
		_think()


func _danger() -> bool:
	for o in world.objects:
		if not o.alive or o.freeze:
			continue
		var to_me: Vector2 = me.global_position - o.global_position
		if to_me.length() < 280.0 and o.linear_velocity.length() > 300.0 and o.linear_velocity.normalized().dot(to_me.normalized()) > 0.8:
			return true
	return false


func _move(delta: float) -> void:
	var diff := foe.global_position - me.global_position
	var dist := diff.length()
	var toward := diff.normalized()
	move_t -= delta
	if move_t <= 0.0:
		move_t = randf_range(0.45, 0.9)
		var band_min: float = [0.0, 190.0, 210.0, 225.0][tier]
		var band_max: float = [0.0, 430.0, 400.0, 390.0][tier]
		if dist > band_min and not world.los(me.global_position, foe.global_position):
			var route := world.find_path(me.global_position, foe.global_position, Wizard.SIZE / 2.0, me.get_rid())
			move_dir = (route[0] - me.global_position).normalized() if not route.is_empty() else toward
		elif dist > band_max:
			move_dir = toward
		elif dist < band_min:
			move_dir = -toward
		else:
			move_dir = toward.orthogonal() * [-0.75, 0.0, 0.75].pick_random()
		var step := me.global_position + move_dir * 52.0
		if world.point_blocked(step, Wizard.SIZE / 2.0):
			move_dir = toward.orthogonal() * [-0.9, 0.9].pick_random()
	me.move_input = move_dir
	if me.chant.is_empty() and move_dir.is_zero_approx():
		me._look_at(toward)
	if _danger() and randf() < [0.0, 0.025, 0.045, 0.07][tier]:
		me.jump_buffer = 0.15


func _near_kinds(kind: String, mat: String = "", radius: float = 520.0) -> int:
	var n := 0
	for o in world.objects:
		if not o.alive or o.anchored or o.is_fixed():
			continue
		if kind != "" and o.kind != kind:
			continue
		if mat != "" and o.substance != mat:
			continue
		if o.heft() > Lex.IMMOVABLE:
			continue
		if o.global_position.distance_to(me.global_position) < radius:
			n += 1
	return n


func _foe_near_flammable() -> bool:
	for o in world.objects:
		if o.alive and Lex.flammable(o.substance) and Magic.rect_gap(o.get_rect(), foe.get_rect()) < Lex.NEAR_DIST:
			return true
	return false


func _think() -> void:
	var opts: Array = []
	if combo_next != "":
		opts.append([combo_next, 100.0])
		combo_next = ""
	var hurt := me.hp < me.max_hp * 0.5
	# ---------------- defence
	if me.has_q("ardens"):
		if tier >= 3:
			opts.append(["solve ego", 90.0])
		else:
			opts.append(["muta ego in non ardens", 80.0])
	if tier >= 3 and (me.has_q("magnes") or me.has_q("gravis") or me.substance == "ferrum"):
		opts.append(["solve ego", 60.0])
	if _danger():
		if tier >= 3:
			opts.append(["crea lapis gelidus ad ego", 70.0])
		if tier >= 2:
			opts.append(["muta ego in lapis", 30.0])
	if tier >= 3 and not foe.chant.is_empty() and randf() < 0.35:
		opts.append(["crea glacies gelidus ad ego", 35.0])
	# ---------------- offence
	var los := world.los(me.global_position + Vector2(0, -20), foe.global_position)
	if not los:
		opts.append(["leva hostis", 30.0])
	for k in ["sphaera", "arca", "liber"]:
		if _near_kinds(k) > 0:
			opts.append(["iace %s ad hostis" % k, (20.0 + (10.0 if k == "sphaera" else 0.0)) * (1.0 if los else 0.15)])
	if _near_kinds("", "lapis") > 0:
		opts.append(["iace lapis ad hostis", 28.0 * (1.0 if los else 0.15)])
	if _near_kinds("liber", "charta") > 0 and randf() < 0.5:
		opts.append(["muta liber in lapis", 18.0])
		if tier >= 2:
			opts.append(["muta omnis liber prope ego in lapis", 14.0])
	if foe.substance == "caro" and not foe.has_q("gravis"):
		opts.append(["muta hostis in gravis", 10.0 + (8.0 if hurt else 0.0)])
	opts.append(["leva hostis", 8.0])
	if tier >= 2:
		if foe.substance == "caro" and not foe.has_q("ardens"):
			opts.append(["muta hostis in ardens", 26.0])
		if _foe_near_flammable():
			opts.append(["muta omnis res prope hostis in ardens", 24.0])
		if _near_kinds("lucerna") > 0:
			opts.append(["iace lucerna ad hostis", 22.0])
		for o in world.objects:
			if o.alive and o.has_q("ardens") and not o.is_fixed() and o.kind != "lucerna":
				opts.append(["iace ardens ad hostis", 20.0])
				break
	if tier >= 3:
		if _near_kinds("", "ferrum", 700.0) >= 2 and not foe.has_q("magnes"):
			opts.append(["muta hostis in magnes", 40.0])
		if _near_kinds("sphaera", "", 600.0) >= 2 and _near_kinds("", "ferrum", 700.0) < 2:
			opts.append(["muta omnis sphaera prope ego in ferrum", 20.0])
		opts.append(["crea ferrum sphaera super hostis", 18.0])
		if me.global_position.distance_to(foe.global_position) < 200.0:
			opts.append(["iace hostis ab ego", 40.0])
		if foe.has_q("magnes") and _near_kinds("", "ferrum", 700.0) > 0:
			opts.append(["iace omnis ferrum ad hostis", 30.0])
	# pick a valid option
	for o in opts:
		o[1] = o[1] * randf_range(0.6, 1.4)
	opts.sort_custom(func(a, b): return a[1] > b[1])
	for o in opts:
		var text: String = o[0]
		if text == last_text and randf() < 0.6:
			continue
		if cooldown.has(text):
			continue
		var p := SpellParser.parse(text)
		if not p["ok"]:
			continue
		var pl := Magic.plan(p["ast"], world, me, foe.global_position)
		if not pl["ok"] or pl["cost"] > me.mana:
			continue
		if pl["verb"] == "iace":
			var good := false
			for t in pl["targets"]:
				if t != me and t != foe and t.heft() <= Lex.IMMOVABLE and not t.is_fixed():
					good = true
			if not good and not ("hostis" in text and text.begins_with("iace hostis")):
				continue
		if me.begin_cast(text, p, foe.global_position) == "":
			last_text = text
			if COOLDOWNS.has(text):
				cooldown[text] = COOLDOWNS[text]
			if text == "muta liber in lapis":
				combo_next = "iace lapis liber ad hostis"
			elif text == "leva hostis":
				combo_next = "iace sphaera ad hostis" if _near_kinds("sphaera") > 0 else "iace res ad hostis"
			elif text == "muta hostis in magnes" and randf() < 0.5:
				combo_next = "iace omnis ferrum ad hostis"
			return
