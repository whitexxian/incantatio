class_name MagicObject
extends RigidBody2D
## Any physical thing in the world: books, crates, spheres, lamps, conjured blocks, barricades, targets, ropes.

const PAPER_BOOK := preload("res://assets/interiors/retro/book.tres")
const WOOD_COFFER := preload("res://assets/interiors/retro/coffer_wood.tres")
const METAL_COFFER := preload("res://assets/interiors/retro/coffer_metal.tres")

var is_wizard := false
var alive := true
var kind := "liber"
var substance := "charta"
var base_kind := ""
var base_material := ""
var base_quals: Array = []
var quals := {}
var anchored := false
var conjured := false
var conj_owner = null
var life := -1.0
var held_by = null
var holds = null
var world
var hp_threshold := 0.0
var size := Vector2(30, 12)
var flash := 0.0
var facing := 1

var lev_time := 0.0
var lev_goal := Vector2.ZERO
var lev_speed := 1.0
var glide_time := 0.0
var glide_goal := Vector2.ZERO
var glide_speed := 1.0
var thrown_time := 0.0
var burn_t := 0.0
var heat := 0.0
var melt := 0.0
var thaw := 0.0
var prev_vel := Vector2.ZERO
var has_way := false
var path: Array = []
var stuck_t := 0.0
var last_caster = null
var cast_age := 99.0
var harmless := 0.0
var launch_vel := Vector2.ZERO
var hit_cd := {}
var anim_t := 0.0
var height := 0.0
var vertical_speed := 0.0
var lev_height := 0.0
var glide_height := 0.0
var falling_spell := false
var shape_node: CollisionShape2D
var pmat := PhysicsMaterial.new()
var base_texture: Texture2D


func setup(w, k: String, m: String, opts: Dictionary = {}) -> void:
	world = w
	var floor: float = maxf(world.ground_height(global_position), 0.0)
	height = opts.get("height", floor)
	falling_spell = opts.get("falling_spell", false)
	kind = k
	substance = m
	base_kind = k
	base_material = m
	base_texture = opts.get("texture")
	anim_t = randf() * 10.0
	anchored = opts.get("anchored", false)
	conjured = opts.get("conjured", false)
	conj_owner = opts.get("owner", null)
	hp_threshold = opts.get("hp", 0.0)
	if conjured and not opts.get("permanent", false):
		life = Lex.CONJURE_LIFE
	collision_layer = 2
	collision_mask = 1 | 2 | 4
	contact_monitor = true
	max_contacts_reported = 6
	can_sleep = true
	linear_damp = 3.0
	gravity_scale = 0.0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	lock_rotation = true
	physics_material_override = pmat
	freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	shape_node = CollisionShape2D.new()
	add_child(shape_node)
	_rebuild_shape()
	if kind in ["funis", "unda"]:
		collision_layer = 0
		collision_mask = 0
	var q: Array = opts.get("quals", [])
	if kind == "lucerna" and not conjured:
		q = q + ["ardens"]
	for x in q:
		quals[x] = true
	if not conjured:
		base_quals = quals.keys()
	_update_physics()
	body_entered.connect(_on_body_entered)


func _rebuild_shape() -> void:
	size = Lex.KIND_DATA[kind]["size"]
	match kind:
		"liber": size = Vector2(30, 21)
		"obex": size = Vector2(27, 40)
		"simulacrum": size = Vector2(28, 32)
		"funis": size = Vector2(10, 20)
	if kind == "sphaera":
		var c := CircleShape2D.new()
		c.radius = size.x / 2.0
		shape_node.shape = c
		lock_rotation = true
	else:
		var r := RectangleShape2D.new()
		r.size = size
		shape_node.shape = r
		lock_rotation = true
		rotation = 0


func heft() -> float:
	if kind == "funis":
		return 0.2
	var m: float = Lex.density(substance) * Lex.KIND_DATA[kind]["vol"]
	if quals.has("gravis"):
		m *= 4.0
	if quals.has("levis"):
		m *= 0.25
	return m


func has_q(q: String) -> bool:
	return quals.has(q)


func is_fixed() -> bool:
	return anchored or quals.has("gelidus") or held_by != null


func get_rect() -> Rect2:
	return Rect2(global_position - size / 2.0, size)


func draw_position() -> Vector2:
	return global_position - Vector2(0, world.height_offset(global_position, height))


func draw_bounds() -> Rect2:
	if kind == "funis":
		return Rect2(draw_position() - Vector2(6, 4), Vector2(12, _rope_length() + 8))
	if kind == "liber" and substance == "charta":
		# Actual opaque book [341,41,9,11] inside the 16px source crop [338,38].
		# Cursor picking follows the visible sprite; physical collision remains Lex.KIND_DATA.
		return Rect2(draw_position()+Vector2(-10,-10),Vector2(18,22))
	return Rect2(draw_position() - size / 2.0, size)


func _update_physics() -> void:
	mass = maxf(0.05, heft())
	pmat.friction = 0.03 if substance == "glacies" else (0.4 if kind == "sphaera" else 0.7)
	pmat.bounce = 0.05
	var suspended := held_by != null or kind in ["funis", "unda"] or falling_spell
	set_deferred("collision_layer", 0 if suspended else 2)
	set_deferred("collision_mask", 0 if suspended else 1 | 2 | 4 | (8 if world.below_ledge(height) else 0))
	var fz := is_fixed()
	if freeze != fz:
		set_deferred("freeze", fz)
	if fz:
		lev_time = 0.0
		glide_time = 0.0
	queue_redraw()


# ------------------------------------------------------------------ spell hooks
func start_levitate(goal: Vector2, dur: float, f: float) -> void:
	lev_time = dur
	lev_height = maxf(0.0, world.ground_height(goal)) + 13.0
	lev_speed = f
	glide_time = 0.0
	sleeping = false
	lev_goal = _set_way(goal)


func start_glide(goal: Vector2, f: float) -> void:
	glide_time = 4.5
	glide_height = maxf(0.0, world.ground_height(goal)) + 9.0
	glide_speed = f
	lev_time = 0.0
	sleeping = false
	glide_goal = _set_way(goal)


## Paths avoid walls and clutter; objects follow the waypoints, falling back to direct steering if stuck.
func _set_way(goal: Vector2) -> Vector2:
	path = world.find_path(global_position, goal, size / 2.0, get_rid())
	var final_goal := goal
	if not path.is_empty():
		final_goal = path.pop_back()
	has_way = not path.is_empty()
	stuck_t = 0.0
	return final_goal


func launch(vel: Vector2, dur: float = 0.35) -> void:
	lev_time = 0.0
	glide_time = 0.0
	thrown_time = dur
	sleeping = false
	launch_vel = vel
	linear_velocity = vel


func apply_material(m: String) -> void:
	if m == substance or kind == "funis":
		return
	if kind == "machina":
		world.fx.text(global_position + Vector2(0, -44), "符文外壳弹开了咒语", Color(1, 0.8, 0.6))
		return
	if kind == "unda":
		# Water only ever freezes; frozen water is still water.
		if m == "glacies":
			add_q("gelidus")
		else:
			world.fx.text(global_position + Vector2(0, -24), "水没有固定的形体", Color(0.7, 0.9, 1))
		return
	substance = m
	if m == "glacies" and quals.has("ardens"):
		world.melt(self)
		return
	_update_physics()
	world.fx.burst(global_position, Color(1, 0.8, 0.4), 10, 90.0)


func apply_kind(k: String) -> void:
	if k == kind or kind in ["funis", "obex", "simulacrum", "unda", "machina"]:
		return
	kind = k
	_rebuild_shape()
	_update_physics()
	world.fx.burst(global_position, Color(0.5, 1, 0.8), 12, 90.0)


func add_q(q: String) -> void:
	if kind == "machina":
		world.fx.text(global_position + Vector2(0, -44), "符文外壳弹开了咒语", Color(1, 0.8, 0.6))
		return
	if kind == "unda":
		if q == "ardens" and not quals.has("gelidus"):
			world.fx.text(global_position + Vector2(0, -24), "水浇灭了火", Color(0.7, 0.9, 1))
			return
		if not q in ["ardens", "gelidus", "fluens"]:
			world.fx.text(global_position + Vector2(0, -24), "水没有固定的形体", Color(0.7, 0.9, 1))
			return
		if q == "gelidus":
			quals.erase("fluens")
	match q:
		"ardens":
			if quals.has("gelidus"):
				quals.erase("gelidus")
				world.fx.text(global_position + Vector2(0, -24), "冰火相消", Color(0.9, 0.9, 1))
				world.fx.burst(global_position, Color(0.9, 0.95, 1), 14, 80.0)
				_update_physics()
				return
			if substance == "glacies":
				world.melt(self)
				return
			if not quals.has("ardens"):
				burn_t = 0.0
		"gelidus":
			if quals.has("ardens"):
				quals.erase("ardens")
				world.fx.text(global_position + Vector2(0, -24), "冰火相消", Color(0.9, 0.9, 1))
				world.fx.burst(global_position, Color(0.9, 0.95, 1), 14, 80.0)
				_update_physics()
				return
			linear_velocity = Vector2.ZERO
		"gravis":
			if quals.has("levis"):
				quals.erase("levis")
				_update_physics()
				return
		"levis":
			if quals.has("gravis"):
				quals.erase("gravis")
				_update_physics()
				return
	quals[q] = true
	_update_physics()


func remove_q(q: String) -> void:
	if quals.has(q):
		quals.erase(q)
		_update_physics()


func dispel() -> void:
	if conjured:
		world.destroy_object(self, "dissolve")
		return
	lev_time = 0.0
	glide_time = 0.0
	quals.clear()
	for q in base_quals:
		quals[q] = true
	if kind != base_kind:
		apply_kind(base_kind)
	substance = base_material
	_update_physics()


func staff_tip() -> Vector2:
	return global_position


# ------------------------------------------------------------------ simulation
func _physics_process(delta: float) -> void:
	if not alive:
		return
	anim_t += delta
	cast_age += delta
	harmless = maxf(0.0, harmless - delta)
	flash = maxf(0.0, flash - delta * 2.0)
	for k in hit_cd.keys():
		hit_cd[k] -= delta
		if hit_cd[k] <= 0:
			hit_cd.erase(k)
	if life > 0.0:
		life -= delta
		if life <= 0.0:
			world.destroy_object(self, "dissolve")
			return
	if freeze or kind == "funis":
		queue_redraw()
		return
	if lev_time > 0.0:
		lev_time -= delta
		var dv := _steer_target(lev_goal) - global_position
		var desired := dv.normalized() * minf(200.0 * lev_speed, dv.length() * 3.0 + (60.0 if has_way else 0.0))
		linear_velocity = linear_velocity.lerp(desired, minf(1.0, delta * 5.0))
		sleeping = false
	elif glide_time > 0.0:
		glide_time -= delta
		var dv2 := _steer_target(glide_goal) - global_position
		if dv2.length() < 8.0 and not has_way:
			glide_time = 0.0
			linear_velocity *= 0.2
		else:
			var desired2 := dv2.normalized() * minf(380.0 * glide_speed, dv2.length() * 6.0 + 24.0)
			linear_velocity = linear_velocity.lerp(desired2, minf(1.0, delta * 8.0))
		sleeping = false
	if thrown_time > 0.0:
		thrown_time -= delta
		linear_velocity = launch_vel
	linear_damp = 0.0 if thrown_time > 0.0 else (0.4 if lev_time > 0.0 or glide_time > 0.0 else 3.2)
	_update_elevation(delta)
	if collision_layer != 0:
		set_collision_mask_value(4, world.below_ledge(height))
	prev_vel = linear_velocity
	queue_redraw()


func _update_elevation(delta: float) -> void:
	if lev_time > 0.0 or glide_time > 0.0:
		height = move_toward(height, lev_height if lev_time > 0.0 else glide_height, 170.0 * delta)
		vertical_speed = 0.0
		return
	if thrown_time > 0.0:
		height = maxf(height, maxf(0.0, world.ground_height(global_position)))
		return
	var floor: float = world.ground_height(global_position)
	if height <= floor:
		height = floor
		vertical_speed = 0.0
		return
	var previous := height
	vertical_speed -= 1400.0 * delta
	height = maxf(floor, height + vertical_speed * delta)
	if falling_spell and previous > floor + 16.0 and height <= floor + 16.0:
		falling_spell = false
		world.falling_impact(self, -vertical_speed)
		_update_physics()
	if height < -35.0:
		world.destroy_object(self, "lost")


func _steer_target(goal: Vector2) -> Vector2:
	if not has_way or path.is_empty():
		has_way = false
		return goal
	var way: Vector2 = path[0]
	if global_position.distance_to(way) < 10.0:
		path.pop_front()
		stuck_t = 0.0
		has_way = not path.is_empty()
		return path[0] if has_way else goal
	if linear_velocity.length() < 15.0:
		stuck_t += get_physics_process_delta_time()
		if stuck_t > 0.5:
			stuck_t = 0.0
			path.pop_front()
			has_way = not path.is_empty()
			return path[0] if has_way else goal
	else:
		stuck_t = 0.0
	return way


func _on_body_entered(body: Node) -> void:
	if not alive:
		return
	var id := body.get_instance_id()
	if hit_cd.has(id):
		return
	hit_cd[id] = 0.35
	if thrown_time > 0.0:
		prev_vel = launch_vel
		thrown_time = 0.0
	world.on_impact(self, body, prev_vel)


# ------------------------------------------------------------------ drawing
static func mat_colors(m: String) -> Array:
	match m:
		"charta": return [Color(0.93, 0.88, 0.74), Color(0.55, 0.46, 0.33), Color(1, 0.98, 0.9)]
		"lignum": return [Color(0.6, 0.4, 0.22), Color(0.36, 0.22, 0.12), Color(0.78, 0.58, 0.36)]
		"lapis": return [Color(0.52, 0.53, 0.58), Color(0.3, 0.3, 0.35), Color(0.7, 0.71, 0.76)]
		"ferrum": return [Color(0.42, 0.47, 0.56), Color(0.2, 0.23, 0.3), Color(0.82, 0.87, 0.96)]
		"glacies": return [Color(0.62, 0.88, 1.0, 0.72), Color(0.4, 0.7, 0.9), Color(0.92, 0.99, 1.0)]
	return [Color(0.8, 0.6, 0.6), Color(0.4, 0.2, 0.2), Color(1, 0.9, 0.9)]


const Art = preload("res://scripts/world/academy_art.gd")

func _draw() -> void:
	if not alive: return
	if kind!="funis":
		draw_texture_rect(Art.texture("shadow"),Rect2(Vector2(-32,-32),Vector2(64,64)),false,Color(1,1,1,0.38))
	var aligned := draw_position().snapped(Vector2(2,2))-global_position
	draw_set_transform(aligned)
	var art: Texture2D = Art.texture(kind+"_"+substance) if kind!="funis" else null
	if kind=="liber" and substance=="charta": art = PAPER_BOOK
	if kind=="arca" and substance in ["lignum","ferrum"]:
		art = WOOD_COFFER if substance=="lignum" else METAL_COFFER
	if base_texture!=null and kind==base_kind and substance==base_material: art = base_texture
	if art!=null:
		var extents := art.get_size()
		draw_texture_rect(art,Rect2(-extents,extents*2),false,Color.WHITE.lerp(Color("#ffe79f"),flash*0.6))
	else:
		var length := _rope_length()
		var segment: AtlasTexture = Art.texture("rope").duplicate()
		segment.region = Rect2(segment.region.position+Vector2(14,0),Vector2(4,32))
		var y := 0.0
		while y<length:
			var strip: AtlasTexture = segment.duplicate()
			strip.region.size.y = minf(32,(length-y)/2)
			draw_texture_rect(strip,Rect2(-4,y,8,strip.region.size.y*2),false)
			y+=64
		draw_texture_rect(Art.texture("pulley"),Rect2(-32,-24,64,64),false)
	if quals.has("gelidus"): draw_texture_rect(Art.texture("frost"),Rect2(-32,-32,64,64),false)
	if quals.has("ardens"):
		var fire: Texture2D = Art.flame(anim_t)
		draw_texture_rect(fire,Rect2(-16,-size.y/2-44,32,64),false)
	if lev_time>0.0 or glide_time>0.0 or quals.has("levis") or conjured:
		for i in 3:
			var p := Vector2(sin(anim_t*2+i*2.1)*size.x*0.6,-fmod(anim_t*24+i*16,32)-4).snapped(Vector2(2,2))
			draw_texture_rect(Art.texture("mote"),Rect2(p-Vector2(16,16),Vector2(32,32)),false,Color(1,1,1,0.65))
	draw_set_transform(Vector2.ZERO)


func _rope_length() -> float:
	if is_instance_valid(holds) and holds.alive:
		return maxf(10.0, height - holds.height - 9.0)
	return 22.0


