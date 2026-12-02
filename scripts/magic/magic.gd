class_name Magic
extends RefCounted
## Turns a parsed spell into meaning (Chinese gloss), a concrete plan in the world, and effects.

const VERB_COLOR := {
	"leva": Color(0.55, 0.85, 1.0), "trahe": Color(0.5, 1.0, 0.8), "iace": Color(1.0, 0.55, 0.4),
	"muta": Color(1.0, 0.8, 0.4), "crea": Color(0.85, 0.65, 1.0), "solve": Color(0.95, 0.95, 1.0)}


# ------------------------------------------------------------------ translation
static func np_zh(np: Dictionary, anchor: bool = false) -> String:
	if np.is_empty():
		return "?"
	var head: String = np["head"]
	if head == "ego":
		return "自己"
	if head == "hostis":
		return "对手"
	if head == "hic":
		return "光标处" if anchor else "光标所指之物"
	var s := "所有" if np["det"] == "omnis" else "最近的"
	if not np["near"].is_empty():
		s += "靠近%s的" % np_zh(np["near"], true)
	var adj: Array = []
	for d in np["descs"]:
		var w: String = d["w"]
		var a: String = (Lex.MAT_ZH[w] + "质") if Lex.pos_of(w) == "mat" else Lex.QUAL_ZH[w]
		adj.append(("非" if d["neg"] else "") + a)
	if not adj.is_empty():
		s += "、".join(adj) + "的"
	s += Lex.KIND_ZH[head] if head != "" else "物体"
	return s


const QUAL_VERB := {"ardens": "燃烧起来", "gelidus": "被冻结", "magnes": "带上磁性", "gravis": "变得沉重", "levis": "变得轻盈", "fluens": "流动起来"}


static func pred_zh(preds: Array) -> String:
	var parts: Array = []
	for d in preds:
		var w: String = d["w"]
		match Lex.pos_of(w):
			"mat": parts.append("变成" + Lex.MAT_ZH[w])
			"kind": parts.append("变成" + Lex.KIND_ZH[w] + "的形状")
			"qual": parts.append(("不再" + Lex.QUAL_ZH[w]) if d["neg"] else QUAL_VERB[w])
	return "，并".join(parts)


static func recipe_zh(np: Dictionary) -> String:
	var r := recipe(np)
	var s := "一个"
	for q in r["quals"]:
		s += Lex.QUAL_ZH[q] + "的"
	return s + Lex.MAT_ZH[r["material"]] + "质" + Lex.KIND_ZH[r["kind"]]


static func translate(ast: Dictionary) -> String:
	var ts: Array = []
	for np in ast["targets"]:
		ts.append(np_zh(np) if ast["verb"] != "crea" else recipe_zh(np))
	var t := "和".join(ts)
	var a: Dictionary = ast["anchor"]
	var prep: String = a["prep"] if not a.is_empty() else ""
	var an: String = np_zh(a["np"], true) if not a.is_empty() else ""
	var side := "" if an == "光标处" else "旁"
	match ast["verb"]:
		"leva":
			match prep:
				"super": return "使%s悬浮到%s上方" % [t, an]
				"ad": return "使%s悬浮到%s%s" % [t, an, side]
				"ab": return "使%s悬浮并远离%s" % [t, an]
			return "使%s悬浮升起" % t
		"trahe":
			match prep:
				"super": return "把%s牵引到%s上方" % [t, an]
				"ad": return "把%s牵引到%s%s" % [t, an, side]
				"ab": return "把%s牵引着远离%s" % [t, an]
			return "把%s牵引到自己身边" % t
		"iace":
			match prep:
				"super": return "把%s掷向%s上方" % [t, an]
				"ad": return "把%s掷向%s" % [t, an]
				"ab": return "把%s从%s处猛然弹开" % [t, an]
			return "把%s掷向光标处" % t
		"muta":
			return "使%s%s" % [t, pred_zh(ast["preds"])]
		"crea":
			match prep:
				"super": return "在%s上方创造%s" % [an, t]
				"ad": return "在%s%s创造%s" % [an, side, t]
			return "在光标处创造%s" % t
		"solve":
			return "解除%s身上的一切魔法" % t
	return "?"


# ------------------------------------------------------------------ resolution
static func recipe(np: Dictionary) -> Dictionary:
	var r := {"material": "lapis", "kind": "cubus", "quals": []}
	for d in np["descs"]:
		if Lex.pos_of(d["w"]) == "mat":
			r["material"] = d["w"]
		else:
			r["quals"].append(d["w"])
	if np["head"] != "" and Lex.pos_of(np["head"]) == "kind":
		r["kind"] = np["head"]
	return r


static func recipe_mass(r: Dictionary) -> float:
	var m: float = Lex.density(r["material"]) * Lex.KIND_DATA[r["kind"]]["vol"]
	if "gravis" in r["quals"]:
		m *= 4.0
	if "levis" in r["quals"]:
		m *= 0.25
	return m


static func _matches(e, np: Dictionary) -> bool:
	var head: String = np["head"]
	# Water is not a thing: "res" skips it, a bare description (aqua, gelidus) does not.
	if head == "res" and (e.is_wizard or e.kind == "unda"):
		return false
	if head != "" and head != "res" and e.kind != head:
		return false
	for d in np["descs"]:
		var w: String = d["w"]
		var ok: bool = (e.substance == w) if Lex.pos_of(w) == "mat" else e.has_q(w)
		if ok == d["neg"]:
			return false
	return true


static func rect_gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return sqrt(dx * dx + dy * dy)


static func resolve_np(np: Dictionary, world, caster, hic: Vector2) -> Array:
	var head: String = np["head"]
	if head == "ego":
		return [caster]
	if head == "hostis":
		var o = world.opponent_of(caster)
		return [o] if o != null and o.alive else []
	if head == "hic":
		var e = world.entity_at(hic)
		return [e] if e != null else []
	var cands: Array = []
	for e in world.get_entities():
		if e == caster or not e.alive:
			continue
		if _matches(e, np):
			cands.append(e)
	if not np["near"].is_empty():
		var refs := resolve_np(np["near"], world, caster, hic)
		var kept: Array = []
		for e in cands:
			if e in refs:
				continue
			for r in refs:
				if rect_gap(e.get_rect(), r.get_rect()) <= Lex.NEAR_DIST:
					kept.append(e)
					break
		cands = kept
	if np["det"] == "omnis" or cands.is_empty():
		return cands
	var best = cands[0]
	var bd := INF
	for e in cands:
		var d: float = e.global_position.distance_squared_to(caster.global_position)
		if d < bd:
			bd = d
			best = e
	return [best]


static func _speed_factor(m: float) -> float:
	return minf(1.0, Lex.FORCE_CAP / maxf(m, 0.01))


static func motion_obstruction(target) -> String:
	if target.heft() > Lex.IMMOVABLE:
		return "目标过重（质量 %d）" % int(target.heft())
	if target.is_fixed():
		return "目标已固定，无法移动"
	return ""


static func preview_warning(p: Dictionary) -> String:
	if not p["ok"]:
		return p["msg"]
	if p["verb"] in ["leva", "trahe", "iace"] and p["targets"].size() == 1:
		return motion_obstruction(p["targets"][0])
	return ""


## Build a concrete plan. Returns {ok, msg, verb, targets, anchor_ent, anchor_pt, cost, ...}
static func plan(ast: Dictionary, world, caster, hic: Vector2) -> Dictionary:
	var r := {"ok": false, "msg": "", "verb": ast["verb"], "targets": [], "anchor_ent": null,
		"anchor_pt": hic, "prep": "", "cost": 0.0, "hic": hic, "ast": ast}
	var verb: String = ast["verb"]
	var a: Dictionary = ast["anchor"]
	if not a.is_empty():
		r["prep"] = a["prep"]
		var anp: Dictionary = a["np"]
		var refs := resolve_np(anp, world, caster, hic)
		if refs.is_empty():
			if anp["head"] == "hic":
				r["anchor_pt"] = hic
			else:
				r["msg"] = "找不到参照物：%s" % np_zh(anp)
				return r
		elif refs.size() == 1:
			r["anchor_ent"] = refs[0]
			r["anchor_pt"] = refs[0].global_position
		else:
			var c := Vector2.ZERO
			for e in refs:
				c += e.global_position
			r["anchor_pt"] = c / refs.size()
	if verb == "crea":
		var rec := recipe(ast["targets"][0])
		var size: Vector2 = Lex.KIND_DATA[rec["kind"]]["size"]
		var pos := _crea_pos(r, caster, size)
		# Opt-in for the continuous architectural study. Legacy courses retain
		# their validated creation rules until the shared-range trial is accepted.
		if world.level.get("uniform_cast_range",false) and caster.global_position.distance_to(pos)>float(world.level.get("cast_range",INF)):
			r["msg"] = "落点超出施法范围，请靠近一些"
			return r
		if world.point_blocked(pos, size * 0.4):
			r["msg"] = "那里没有容纳造物的空间"
			return r
		r["recipe"] = rec
		r["pos"] = pos
		r["cost"] = 8.0 + recipe_mass(rec) * 0.5 + rec["quals"].size() * 4.0
		r["ok"] = true
		return r
	var targets: Array = []
	for np in ast["targets"]:
		var found := resolve_np(np, world, caster, hic)
		if found.is_empty():
			r["msg"] = "找不到目标：%s" % np_zh(np)
			return r
		for e in found:
			if not e in targets:
				targets.append(e)
	var reach: float = world.level.get("cast_range", INF)
	for target in targets:
		if rect_gap(caster.get_rect(), target.get_rect()) > reach:
			r["msg"] = "目标超出施法范围，请靠近一些"
			return r
	if not a.is_empty() and caster.global_position.distance_to(r["anchor_pt"]) > reach:
		r["msg"] = "落点超出施法范围，请靠近一些"
		return r
	r["targets"] = targets
	var cost := 0.0
	var npred: int = ast["preds"].size()
	for t in targets:
		var m: float = t.heft()
		var c := 0.0
		match verb:
			"leva", "trahe": c = 4.0 * (1.0 + m / 25.0)
			"iace": c = 5.0 * (1.0 + m / 30.0)
			"muta": c = 4.0 * npred * (1.0 + m / 40.0)
			"solve": c = 3.0
		if t.is_wizard:
			c *= 1.5
		cost += c
	cost += {"leva": 5.0, "trahe": 5.0, "iace": 7.0, "muta": 5.0, "solve": 4.0}[verb]
	r["cost"] = cost
	r["ok"] = true
	return r


static func _crea_pos(r: Dictionary, caster, size: Vector2) -> Vector2:
	var ent = r["anchor_ent"]
	var pt: Vector2 = r["anchor_pt"]
	if r["prep"] == "super":
		return pt
	if r["prep"] == "ad":
		if ent == null:
			return pt
		var direction: Vector2 = caster.heading if ent == caster else (caster.global_position - pt).normalized()
		if direction.is_zero_approx():
			direction = Vector2.DOWN
		var footprint: Vector2 = ent.get_rect().size
		return pt + direction * (maxf(footprint.x, footprint.y) * 0.5 + maxf(size.x, size.y) * 0.5 + 9.0)
	return r["hic"]


static func goal_for(p: Dictionary, target, caster, index: int, count: int) -> Vector2:
	var verb: String = p["verb"]
	var source: Vector2 = target.global_position
	var pt: Vector2 = p["anchor_pt"]
	var ent = p["anchor_ent"]
	var spread := (index - (count - 1) / 2.0) * 40.0
	var axis: Vector2 = (pt - caster.global_position).normalized().orthogonal()
	if axis.is_zero_approx():
		axis = Vector2.RIGHT
	match p["prep"]:
		"ad":
			if ent != null and verb != "iace":
				var direction: Vector2 = (source - pt).normalized()
				if direction.is_zero_approx():
					direction = caster.heading
				var a: Vector2 = ent.get_rect().size
				var b: Vector2 = target.get_rect().size
				pt += direction * ((maxf(a.x, a.y) + maxf(b.x, b.y)) * 0.5 + 5.0)
			return pt + axis * spread
		"super":
			return pt + axis * spread
		"ab":
			var away: Vector2 = (source - pt).normalized()
			if away.is_zero_approx():
				away = caster.heading
			return source + away * 220.0
	match verb:
		"trahe":
			return source if target == caster else caster.global_position + caster.heading * 53.0 + caster.heading.orthogonal() * spread
		"iace":
			return p["hic"] + axis * spread * 0.3
	return source


# ------------------------------------------------------------------ execution
static func execute(p: Dictionary, world, caster) -> void:
	var verb: String = p["verb"]
	var col: Color = VERB_COLOR[verb]
	var tip: Vector2 = caster.staff_tip()
	if verb == "crea":
		var rec: Dictionary = p["recipe"]
		var floor: float = maxf(world.ground_height(p["pos"]), 0.0)
		var anchor = p["anchor_ent"]
		var high: bool = p["prep"] == "super"
		var altitude := maxf(floor, anchor.height if anchor != null else floor) + 67.0 if high else floor
		if not high and world.ground_height(p["pos"]) < 0.0 and "gelidus" in rec["quals"]:
			altitude = 9.0
		var o = world.spawn_object(rec["kind"], rec["material"], p["pos"], {
			"quals": rec["quals"], "conjured": true, "owner": caster, "height": altitude, "falling_spell": high})
		world.fx.beam(tip, o.draw_position(), col)
		world.fx.burst(o.draw_position(), col, 24, 160.0)
		Sfx.play("crea")
		if o != null:
			o.flash = 1.0
		return
	var targets: Array = p["targets"]
	var n := targets.size()
	for i in n:
		var t = targets[i]
		if not t.alive:
			continue
		world.fx.beam(tip, t.draw_position(), col)
		t.flash = 1.0
		if caster.is_player:
			t.set_meta("player_targeted", true)
		if not t.is_wizard:
			t.last_caster = caster
			t.cast_age = 0.0
		match verb:
			"leva", "trahe", "iace":
				var obstruction := motion_obstruction(t)
				if not obstruction.is_empty():
					world.fx.text(t.draw_position() + Vector2(0, -32), obstruction, Color("#f4baa7"))
					continue
				var f := _speed_factor(t.heft())
				var goal := goal_for(p, t, caster, i, n)
				var anchor = p["anchor_ent"]
				if verb == "leva":
					t.start_levitate(goal, Lex.WIZ_DURATION if t.is_wizard else Lex.LEV_TIME, f)
					if p["prep"] == "super" and anchor != null:
						t.lev_height = maxf(t.lev_height, anchor.height + 32.0)
				elif verb == "trahe":
					t.start_glide(goal, f)
					if p["prep"] == "super" and anchor != null:
						t.glide_height = maxf(t.glide_height, anchor.height + 27.0)
				else:
					var dir: Vector2 = (goal - t.global_position).normalized()
					if dir == Vector2.ZERO:
						dir = caster.heading
					var spd := 900.0 * f
					var dist: float = (goal - t.global_position).length()
					if p["prep"] == "ab":
						dist = 260.0
					t.launch(dir * spd, clampf(dist / spd, 0.15, 1.0))
			"muta":
				var preds: Array = p["ast"]["preds"]
				for d in preds:
					if Lex.pos_of(d["w"]) == "mat":
						t.apply_material(d["w"])
				for d in preds:
					if Lex.pos_of(d["w"]) == "kind" and t.alive:
						t.apply_kind(d["w"])
				for d in preds:
					if Lex.pos_of(d["w"]) == "qual" and t.alive:
						if d["neg"]:
							t.remove_q(d["w"])
						else:
							t.add_q(d["w"])
			"solve":
				t.dispel()
				world.fx.burst(t.global_position, col, 14, 120.0)
	Sfx.play(verb)
