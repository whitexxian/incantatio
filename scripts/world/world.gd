class_name World
extends Node2D
## Builds a level from ASCII data and runs the unified world rules:
## Elevation, fire, ice, magnetism, impacts, pressure plates, gates and braziers.

signal object_destroyed(obj, how)
signal wizard_died(wiz)

const T := 40.0
const COLS := 32
const ROWS := 13
const W := COLS * T
const H := ROWS * T
const PIT_BOTTOM := -120.0
const ARCHIVE_CLASSROOM := preload("res://scenes/academy/archive_classroom.tscn")
const PRACTICE_WEIGHT := preload("res://assets/interiors/retro/weight.tres")

var mode := "lesson"
var level: Dictionary = {}
var grid: Array = []
var objects: Array = []
var wizards: Array = []
var player: Wizard
var enemy: Wizard
var plates: Array = []
var gates: Array = []
var braziers: Array = []
var zones := {}
var door := Rect2()
var has_door := false
var fx: FxLayer
var obj_layer: Node2D
var shake_amt := 0.0
var t := 0.0
var spawn_timer := 0.0
var palette := {}
var cam: Camera2D
var archivist: Sprite2D
var mezzanine_door: Sprite2D
var study_desk: Sprite2D
var practice_origin: Marker2D
var practice_stone: MagicObject
var mounted_stone: MagicObject
var course_exit := Vector2(1136,504)


func build(lv: Dictionary) -> void:
	level = lv
	mode = lv.get("mode", "lesson")
	palette = lv["palette"]
	grid = lv["rows"]
	obj_layer = Node2D.new()
	obj_layer.y_sort_enabled = true
	add_child(obj_layer)
	fx = FxLayer.new()
	fx.z_index = 90
	add_child(fx)
	cam = Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	cam.position.y = -80
	add_child(cam)
	cam.make_current()
	var walls := StaticBody2D.new()
	walls.collision_layer = 1
	add_child(walls)
	if level.has("ledge"):
		var ledge := StaticBody2D.new()
		ledge.collision_layer = 8
		ledge.collision_mask = 0
		add_child(ledge)
		var x: float = float(level["ledge"]["column"]) * T
		_add_rect(ledge, Rect2(x, T, 2.0, H - T * 2.0))
	var props := {
		"b": ["liber", "charta"], "c": ["arca", "lignum"], "C": ["arca", "ferrum"],
		"k": ["arca", "lapis"], "q": ["arca", "glacies"], "o": ["sphaera", "ferrum"],
		"w": ["sphaera", "lignum"], "s": ["sphaera", "lapis"], "L": ["lucerna", "ferrum"],
		"I": ["cubus", "glacies", {"anchored": true}], "M": ["cubus", "ferrum", {"anchored": true}],
		"W": ["obex", "lignum", {"anchored": true}],
		"T": ["simulacrum", "lignum", {"anchored": true, "hp": 600.0}],
		"X": ["simulacrum", "ferrum", {"anchored": true, "hp": 9000.0}],
	}
	var legend: Dictionary = lv.get("legend", {})
	for y in ROWS:
		for x in COLS:
			var mark: String = grid[y][x]
			var cell := Rect2(x * T, y * T, T, T)
			var pt := cell.get_center()
			if legend.has(mark):
				var spec: Dictionary = legend[mark]
				spawn_object(spec["kind"], spec["material"], pt, spec)
			elif props.has(mark):
				var spec: Array = props[mark]
				spawn_object(spec[0], spec[1], pt, spec[2] if spec.size() > 2 else {})
			else:
				match mark:
					"#":
						if x == 0 or grid[y][x - 1] != "#":
							var end := x + 1
							while end < COLS and grid[y][end] == "#":
								end += 1
							_add_rect(walls, Rect2(cell.position, Vector2((end - x) * T, T)))
					"P": player = _make_wizard(pt, true)
					"H": enemy = _make_wizard(pt, false)
					"E":
						door = cell.grow(5)
						has_door = true
					"F":
						var bowl := cell.grow(-8)
						braziers.append({"rect": bowl, "lit": false})
						_add_rect(walls, bowl)
					"Z", "Y": zones[mark] = zones[mark].merge(cell) if zones.has(mark) else cell
					"_":
						if x == 0 or grid[y][x - 1] != "_":
							var end := x + 1
							while end < COLS and grid[y][end] == "_":
								end += 1
							_add_plate(Rect2(cell.position, Vector2((end - x) * T, T)).grow(-2))
					"G":
						if y == 0 or grid[y - 1][x] != "G":
							var end := y + 1
							while end < ROWS and grid[end][x] == "G":
								end += 1
							_add_gate(Rect2(cell.position + Vector2(6, 0), Vector2(T - 12, (end - y) * T)))
					"R": _build_suspension(pt)
	if level["id"] == "l1":
		var archive_scene: PackedScene = load("res://scenes/academy/archive_%s.tscn" % Game.art_pack)
		var archive := archive_scene.instantiate() as Node2D
		archive.z_index = -10
		add_child(archive)
		var fixtures: Node2D = archive.get_node("Fixtures")
		archivist = fixtures.get_node("Mentor")
		mezzanine_door = fixtures.get_node("MezzanineDoor")
		study_desk = fixtures.get_node("ArchivistsDesk")
		fixtures.reparent(obj_layer)
		practice_origin = archive.get_node("Practice/LooseStone")
		var base: Marker2D = archive.get_node("Practice/MountedStone")
		practice_stone = spawn_object("sphaera", "lapis", practice_origin.global_position, {"texture": PRACTICE_WEIGHT})
		mounted_stone = spawn_object("sphaera", "lapis", base.global_position, {"anchored": true, "texture": PRACTICE_WEIGHT})
	else:
		var environment: Node2D = load("res://scenes/curriculum/"+level.id+".tscn").instantiate()
		add_child(environment)
		var fixtures: Node2D = environment.get_node("Fixtures")
		course_exit = fixtures.get_node("CourseExit").global_position
		fixtures.reparent(obj_layer)
	player.display_name = "你"
	if enemy != null:
		enemy.display_name = lv.get("enemy_name", "对手")


func reset_practice_stone() -> bool:
	var point := practice_origin.global_position
	if not box_clear(point, practice_stone.size * 0.5, practice_stone.get_rid()):
		return false
	practice_stone.lev_time = 0.0
	practice_stone.glide_time = 0.0
	practice_stone.thrown_time = 0.0
	practice_stone.vertical_speed = 0.0
	practice_stone.height = ground_height(point)
	practice_stone.linear_velocity = Vector2.ZERO
	practice_stone.global_position = point
	practice_stone.sleeping = false
	return true


func _add_plate(rect: Rect2) -> void:
	plates.append({"rect": rect, "weight": 0.0, "pressed": false, "need": level.get("plate", 15.0)})


func _add_gate(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	add_child(body)
	gates.append({"rect": rect, "open": 0.0, "shape": _add_rect(body, rect), "timer": 0.0})


func _build_suspension(pt: Vector2) -> void:
	_add_plate(Rect2(pt - Vector2(39, 28), Vector2(78, 56)))
	var rope := spawn_object("funis", "lignum", pt, {"anchored": true, "height": 82.0})
	var crate := spawn_object("arca", "ferrum", pt, {"height": 49.0})
	rope.holds = crate
	crate.held_by = rope
	crate._update_physics()


func _add_rect(body: StaticBody2D, r: Rect2) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.get_center()
	body.add_child(cs)
	return cs


func _make_wizard(pos: Vector2, is_player: bool) -> Wizard:
	var w := Wizard.new()
	w.position = pos
	obj_layer.add_child(w)
	w.setup(self, is_player)
	w.died.connect(func(x): wizard_died.emit(x))
	wizards.append(w)
	return w


func spawn_object(kind: String, mat: String, pos: Vector2, opts: Dictionary = {}) -> MagicObject:
	if level.get("id", "") == "l1" and kind == "liber":
		opts["texture"] = load("res://assets/interiors/%s/book.tres" % Game.art_pack)
	if level.get("id", "") == "l1" and kind == "sphaera":
		opts["texture"] = load("res://assets/interiors/%s/weight.tres" % Game.art_pack)
	var o := MagicObject.new()
	o.position = pos
	obj_layer.add_child(o)
	o.setup(self, kind, mat, opts)
	objects.append(o)
	if o.conjured and o.conj_owner != null:
		var mine: Array = objects.filter(func(x): return x.alive and x.conjured and x.conj_owner == o.conj_owner)
		if mine.size() > 5:
			destroy_object(mine[0], "dissolve")
	if opts.get("quals", []).has("ardens") and mat == "glacies":
		o.quals.erase("ardens")
	return o


func destroy_object(o: MagicObject, how: String) -> void:
	if not o.alive:
		return
	o.alive = false
	objects.erase(o)
	var p := o.global_position
	match how:
		"burn":
			fx.smoke(p, Color(0.2, 0.18, 0.2, 0.7), 10)
			fx.burst(p, Color(1, 0.6, 0.2), 14, 120.0)
		"melt":
			fx.smoke(p, Color(0.85, 0.92, 1.0, 0.6), 12)
			fx.burst(p, Color(0.6, 0.85, 1.0), 16, 140.0, 500.0)
		"break":
			fx.burst(p, Color(0.9, 0.75, 0.5), 24, 220.0, 600.0, 3.5)
		"dissolve":
			fx.burst(p, Color(0.8, 0.6, 1.0), 18, 90.0, -40.0)
		_:
			pass
	if o.holds != null and is_instance_valid(o.holds):
		o.holds.held_by = null
		o.holds._update_physics()
		o.holds.sleeping = false
	if o.held_by != null and is_instance_valid(o.held_by):
		o.held_by.holds = null
		destroy_object(o.held_by, how)
	object_destroyed.emit(o, how)
	if how != "lost":
		Sfx.play({"burn": "fire", "melt": "freeze", "break": "impact", "dissolve": "solve"}.get(how, "impact"))
	o.queue_free()


func melt(o: MagicObject) -> void:
	var r := o.get_rect()
	for e in get_entities():
		if e == o or not e.has_q("ardens"):
			continue
		if Magic.rect_gap(r, e.get_rect()) < 40.0 and (e.is_wizard or Lex.flammable(e.substance)):
			e.remove_q("ardens")
			fx.text(e.global_position + Vector2(0, -24), "被融水浇灭", Color(0.7, 0.9, 1))
	destroy_object(o, "melt")


func get_entities() -> Array:
	var out: Array = []
	for o in objects:
		if o.alive:
			out.append(o)
	for w in wizards:
		if w.alive:
			out.append(w)
	return out


func opponent_of(w):
	if w == player:
		return enemy
	if w == enemy:
		return player
	return null


func entity_at(pt: Vector2):
	var best = null
	var nearest := INF
	for e in get_entities():
		var bounds: Rect2 = e.draw_bounds().grow(5)
		if bounds.has_point(pt):
			var distance: float = bounds.get_center().distance_squared_to(pt)
			if distance < nearest:
				best = e
				nearest = distance
	return best


func ground_height(pt: Vector2) -> float:
	var cell := Vector2i((pt / T).floor())
	if cell.x >= 0 and cell.x < COLS and cell.y >= 0 and cell.y < ROWS and grid[cell.y][cell.x] == "~":
		return PIT_BOTTOM
	var ledge: Dictionary = level.get("ledge", {})
	return float(ledge["height"]) if not ledge.is_empty() and pt.x >= float(ledge["column"]) * T else 0.0


func height_offset(pt: Vector2, height: float) -> float:
	return clampf(height - maxf(0.0, ground_height(pt)), -30, 110)


func below_ledge(altitude: float) -> bool:
	return level.has("ledge") and altitude + 2.0 < float(level["ledge"]["height"])


func support_height(pt: Vector2, altitude: float) -> float:
	var support := ground_height(pt)
	for o in objects:
		if not o.alive or o.kind not in ["arca", "cubus"] or o.held_by != null:
			continue
		if support < 0.0 and not o.has_q("gelidus"):
			continue
		var surface: float = o.height + (18.0 if o.kind == "arca" else 20.0)
		if altitude >= surface - 5.0 and o.get_rect().grow(1.0).has_point(pt):
			support = maxf(support, surface)
	return support


func can_cross(pt: Vector2, altitude: float) -> bool:
	if ground_height(pt) > altitude + 2.0:
		return false
	for ob in objects:
		var solid: bool = ob.anchored or ob.heft() > Lex.IMMOVABLE
		if solid and ob.kind != "funis" and ob.held_by == null and ob.get_rect().has_point(pt):
			return false
	return true


func falling_impact(obj: MagicObject, speed: float) -> void:
	for w in wizards:
		if w.alive and w != obj.conj_owner and w.global_position.distance_to(obj.global_position) < 31:
			w.take_damage(clampf(obj.heft() * speed / 325.0, 3.0, 25.0), obj)
			fx.burst(w.global_position, Color(1, 0.82, 0.53), 12, 120.0)


func point_blocked(pt: Vector2, half: Vector2) -> bool:
	if pt.x < T or pt.x > W - T or pt.y < T or pt.y > H - T:
		return true
	var q := PhysicsShapeQueryParameters2D.new()
	var sh := RectangleShape2D.new()
	sh.size = half * 2.0
	q.shape = sh
	q.transform = Transform2D(0, pt)
	q.collision_mask = 1
	return not get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


func shake(a: float) -> void:
	shake_amt = maxf(shake_amt, a)


## Clearance test against walls and other objects (excluding `self_rid`).
func box_clear(pt: Vector2, half: Vector2, self_rid: RID) -> bool:
	if pt.x < T or pt.x > W - T or pt.y < T or pt.y > H - T:
		return false
	var q := PhysicsShapeQueryParameters2D.new()
	var sh := RectangleShape2D.new()
	sh.size = half * 2.0
	q.shape = sh
	q.transform = Transform2D(0, pt)
	q.collision_mask = 1 | 2
	q.exclude = [self_rid]
	return get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


func los(a: Vector2, b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b, 1)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _seg_clear(a: Vector2, b: Vector2, half: Vector2, rid: RID) -> bool:
	var L := a.distance_to(b)
	var n := int(ceil(L / 10.0))
	for i in range(1, n + 1):
		if not box_clear(a.lerp(b, float(i) / n), half, rid):
			return false
	return true


## Planar routes use the same collision geometry as wizard movement.
func find_path(from: Vector2, to: Vector2, half: Vector2, rid: RID) -> Array:
	var margin := half * 0.9
	var goal := to
	if not box_clear(goal, margin, rid):
		var nearest := INF
		for offset in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2(-1, -1),
				Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			for distance in [8.0, 18.0, 32.0, 46.0]:
				var candidate: Vector2 = to + offset * distance
				var score: float = candidate.distance_squared_to(to)
				if score < nearest and box_clear(candidate, margin, rid):
					nearest = score
					goal = candidate
	if _seg_clear(from, goal, margin, rid):
		return [goal]

	var step := T / 2.0
	var graph := AStarGrid2D.new()
	graph.region = Rect2i(0, 0, COLS * 2, ROWS * 2)
	graph.cell_size = Vector2.ONE * step
	graph.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	graph.update()
	var start := Vector2i((from / step).round())
	var finish := Vector2i((goal / step).round())
	if not graph.region.has_point(start) or not graph.region.has_point(finish):
		return [goal]
	for y in graph.region.size.y:
		for x in graph.region.size.x:
			var cell := Vector2i(x, y)
			if cell != start:
				graph.set_point_solid(cell, not box_clear(graph.get_point_position(cell), margin, rid))
	var route := graph.get_point_path(start, finish, true)
	var points: Array = []
	var origin := from
	for i in range(1, route.size()):
		if i + 1 == route.size() or not _seg_clear(origin, route[i + 1], margin, rid):
			points.append(route[i])
			origin = route[i]
	if _seg_clear(origin, goal, margin, rid) or points.is_empty():
		points.append(goal)
	return points


func cell_solid(c: int, r: int) -> bool:
	if c < 0 or c >= COLS or r < 0 or r >= ROWS:
		return true
	return grid[r][c] == "#"


# ------------------------------------------------------------------ impacts
func on_impact(o: MagicObject, body: Node, pv: Vector2) -> void:
	var speed := pv.length()
	var m := o.heft()
	if body is Wizard:
		var w: Wizard = body
		if absf(o.height - w.height) > 33.0:
			return
		if (w == o.last_caster and o.cast_age < 0.8) or o.harmless > 0.0:
			return
		if w.impact_cd > 0.0:
			return
		var rel := pv - w.velocity
		var along := rel.dot((w.global_position - o.global_position).normalized())
		if along > 260.0:
			var dmg := clampf(m * along / 700.0, 0.0, 25.0)
			if dmg >= 1.0:
				w.take_damage(dmg, o)
				w.impact_cd = 0.3
				w.velocity += pv.normalized() * minf(450.0, along * m / (m + w.heft()))
				fx.burst(w.global_position, Color(1, 0.85, 0.6), 12, 160.0)
				Sfx.play("impact")
		return
	if body is MagicObject and body.hp_threshold > 0.0 and body.alive:
		var mom := m * speed
		if mom >= body.hp_threshold:
			destroy_object(body, "break")
			shake(6.0)
		elif speed > 150.0:
			fx.text(body.global_position + Vector2(0, -40), "力道不足 %d/%d" % [int(mom), int(body.hp_threshold)], Color(1, 0.8, 0.6))
			Sfx.play("thud")
		return
	if speed > 320.0:
		fx.burst(o.global_position + pv.normalized() * 10.0, Color(0.85, 0.8, 0.7, 0.8), 6, 80.0)
		Sfx.play("thud")
		shake(minf(5.0, m * speed / 4000.0))


# ------------------------------------------------------------------ world rules
func _physics_process(delta: float) -> void:
	t += delta
	var ents := get_entities()
	_rule_fire(ents, delta)
	_rule_magnet(ents)
	_rule_plates(ents, delta)
	if mode != "duel":
		return
	spawn_timer += delta
	if spawn_timer < 6.0:
		return
	spawn_timer = 0.0
	var movable := objects.filter(func(o): return o.alive and not o.anchored and not o.conjured)
	if movable.size() >= 12:
		return
	var pool: Array = level.get("spawn_pool", [["liber", "charta"]])
	for attempt in 12:
		var pt := Vector2(randf_range(115, W - 115), randf_range(95, H - 95))
		if not box_clear(pt, Vector2(24, 24), RID()) or player.global_position.distance_to(pt) < 70.0 or enemy.global_position.distance_to(pt) < 70.0:
			continue
		var pick: Array = pool.pick_random()
		var obj := spawn_object(pick[0], pick[1], pt, {"height": 32.0})
		obj.harmless = 3.0
		fx.burst(pt, Color(0.8, 0.7, 1.0), 16, 100.0, 0.0)
		break


func _process(delta: float) -> void:
	shake_amt = maxf(0.0, shake_amt - delta * 30.0)
	var amplitude := shake_amt * shake_amt / 24.0
	cam.offset = Vector2(sin(t * 43.0), sin(t * 51.0)) * amplitude
	if archivist != null:
		_animate_archivist()
	_refresh_mechanism_art()


func _animate_archivist() -> void:
	var offset := player.global_position - archivist.global_position
	var direction := 0
	if offset.length_squared() < 150.0 * 150.0:
		if absf(offset.x) > absf(offset.y):
			direction = 1 if offset.x < 0.0 else 2
		elif offset.y < 0.0:
			direction = 3
	var idle := 1 if fmod(t, 1.8) >= 1.32 else 0
	archivist.frame_coords = Vector2i(idle, direction)


func _heat(e, delta: float) -> void:
	if e.is_wizard:
		if not e.has_q("ardens"):
			e.ignite()
		return
	if e.kind == "lucerna" and e.has_q("ardens"):
		return
	if e.substance == "glacies":
		e.melt += delta
		if e.melt >= 0.8:
			melt(e)
		return
	if e.has_q("gelidus"):
		e.thaw += delta
		if e.thaw >= 1.0:
			e.thaw = 0.0
			e.remove_q("gelidus")
			fx.text(e.global_position + Vector2(0, -24), "解冻", Color(0.9, 0.95, 1))
		return
	if Lex.flammable(e.substance) and not e.has_q("ardens"):
		e.heat += delta
		if e.heat >= 0.35:
			e.add_q("ardens")
			Sfx.play("fire")


func _rule_fire(ents: Array, delta: float) -> void:
	var sources: Array = []
	for e in ents:
		if not e.has_q("ardens"):
			continue
		sources.append(e.get_rect())
		if not e.is_wizard and Lex.flammable(e.substance):
			e.burn_t += delta
			var limit: float = {"charta": 2.5, "lignum": 6.0}[e.substance]
			if e.kind == "obex":
				limit = 4.0
			if e.kind == "funis":
				limit = 1.5
			if e.burn_t >= limit:
				destroy_object(e, "burn")
	for b in braziers:
		if b["lit"]:
			sources.append(b["rect"].grow_individual(0, 14, 0, 0))
		else:
			for e in ents:
				if e.alive and e.has_q("ardens") and Magic.rect_gap(e.get_rect(), b["rect"]) < 8.0:
					b["lit"] = true
					fx.burst(b["rect"].get_center() + Vector2(0, -16), Color(1, 0.6, 0.2), 30, 160.0, -80.0)
					Sfx.play("fire")
					break
	if sources.is_empty():
		return
	for e in ents:
		if not e.alive:
			continue
		var er: Rect2 = e.get_rect()
		for s in sources:
			if s == er:
				continue
			if Magic.rect_gap(er, s) < 8.0:
				_heat(e, delta)
				break


func _rule_magnet(ents: Array) -> void:
	for mg in ents:
		if not mg.has_q("magnes"):
			continue
		for f in ents:
			if f == mg or f.substance != "ferrum":
				continue
			var d: Vector2 = f.global_position - mg.global_position
			var dist := d.length()
			if dist > 340.0 or dist < 1.0:
				continue
			var force := minf(120000.0, 2.5e9 / (dist * dist + 2500.0))
			var dir := d / dist
			_push(f, -dir * force)
			_push(mg, dir * force)


func _push(e, f: Vector2) -> void:
	if e.is_wizard:
		if not e.is_fixed():
			e.ext_force += f
	elif not e.freeze and not e.is_fixed():
		e.sleeping = false
		e.apply_central_force(f)


func _rule_plates(ents: Array, delta: float) -> void:
	var all_pressed := not plates.is_empty()
	for plate in plates:
		var rect: Rect2 = plate["rect"]
		var weight := 0.0
		for e in ents:
			if e.kind != "funis" and absf(e.height - ground_height(e.global_position)) < 4.0 and rect.has_point(e.global_position):
				weight += e.heft()
		var pressed: bool = weight >= plate["need"]
		if pressed != plate["pressed"]:
			Sfx.play("plate")
		plate["weight"] = weight
		plate["pressed"] = pressed
		all_pressed = all_pressed and pressed
	for g in gates:
		var area: Rect2 = g["rect"]
		var occupied: bool = g["open"] > 0.7 and ents.any(func(e): return area.grow(4).intersects(e.get_rect()))
		g["timer"] = 0.6 if all_pressed or occupied else maxf(0.0, g["timer"] - delta)
		var before: float = g["open"]
		g["open"] = move_toward(before, 1.0 if g["timer"] > 0.0 else 0.0, delta * 2.5)
		var shape: CollisionShape2D = g["shape"]
		var opened: bool = g["open"] > 0.7
		if shape.disabled != opened:
			shape.set_deferred("disabled", opened)
		if before == 0.0 and g["open"] > 0.0:
			Sfx.play("gate")


func zone_count(z: String, kind: String, mat: String) -> int:
	if not zones.has(z):
		return 0
	var zr: Rect2 = zones[z]
	var n := 0
	for o in objects:
		if not o.alive:
			continue
		if kind != "" and o.kind != kind:
			continue
		if mat != "" and o.substance != mat:
			continue
		if zr.has_point(o.global_position) and o.linear_velocity.length() < 40.0 and o.lev_time <= 0.0 and o.glide_time <= 0.0:
			n += 1
	return n


# ------------------------------------------------------------------ texture-backed mechanisms
const Art = preload("res://scripts/world/academy_art.gd")
var mechanism_nodes: Array = []

func _mechanism_node(texture_name: String, rect: Rect2, depth: int) -> NinePatchRect:
	var node := NinePatchRect.new()
	node.texture = Art.texture(texture_name)
	node.position = rect.position
	node.scale = Vector2(2,2)
	node.size = rect.size/2
	node.patch_margin_left = 4
	node.patch_margin_top = 4
	node.patch_margin_right = 4
	node.patch_margin_bottom = 4
	node.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	node.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
	node.z_index = depth
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	return node

func _refresh_mechanism_art() -> void:
	if mechanism_nodes.is_empty():
		for plate in plates:
			var node := _mechanism_node("plate",plate.rect,-1)
			mechanism_nodes.append({"node":node,"data":plate,"kind":"plate"})
		for gate in gates:
			var node := _mechanism_node("gate",gate.rect,1)
			node.patch_margin_left = 2
			node.patch_margin_right = 2
			# Crop the actual fourteen-pixel gate body, never stretch padding.
			var tex: AtlasTexture = Art.texture("gate").duplicate()
			tex.region.size.x = 14
			node.texture = tex
			mechanism_nodes.append({"node":node,"data":gate,"kind":"gate"})
		for bowl in braziers:
			var body := Sprite2D.new()
			body.texture = Art.texture("brazier")
			body.position = bowl.rect.get_center()
			body.scale = Vector2(2,2)
			obj_layer.add_child(body)
			var fire := Sprite2D.new()
			fire.position = Vector2(0,-18)
			body.add_child(fire)
			mechanism_nodes.append({"node":fire,"data":bowl,"kind":"brazier"})
	for item in mechanism_nodes:
		match item.kind:
			"plate": item.node.texture = Art.texture("plate_active" if item.data.pressed else "plate")
			"gate":
				item.node.visible = item.data.open<0.96
				item.node.modulate.a = 1-item.data.open
			"brazier":
				item.node.texture = Art.flame(t)
				item.node.visible = item.data.lit
