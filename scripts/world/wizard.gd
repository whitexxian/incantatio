class_name Wizard
extends CharacterBody2D

signal cast_finished(wiz, text, plan)
signal cast_failed(wiz, msg)
signal died(wiz)

const SIZE := Vector2(24, 24)
const RUN := 220.0
const JUMP := 348.0
const FALL_ACCEL := 1720.0
const APPRENTICE_SHEET := preload("res://assets/characters/apprentice_archive.png")
const MENTOR_SHEET := preload("res://assets/characters/mentor.png")
const STATE_SHADER := preload("res://assets/shaders/character_state.gdshader")
const APPRENTICE_FEET := Vector2(18, 35)
const ART_SCALE := 2.0
const STAFF_PIXELS := [Vector2(26, 16), Vector2(7, 16), Vector2(29, 16), Vector2(26, 15)]
const POSE_HEIGHT := [0, -1, 0, -1, 0, -1, 1, -1, 1, -2]

var is_wizard := true
var is_player := true
var alive := true
var kind := "wizard"
var substance := "caro"
var display_name := "你"
var robe := Color(0.25, 0.4, 0.85)
var trim := Color(1.0, 0.85, 0.45)
var world
var hp := 100.0
var max_hp := 100.0
var mana := 100.0
var max_mana := 100.0
var mana_regen := 25.0
var mat_time := 0.0
var quals := {}  # name -> seconds left
var lev_time := 0.0
var lev_goal := Vector2.ZERO
var lev_guided := false
var lev_height := 0.0
var lev_strength := 1.0
var glide_time := 0.0
var glide_goal := Vector2.ZERO
var glide_height := 0.0
var glide_strength := 1.0
var thrown_time := 0.0
var launch_velocity := Vector2.ZERO
var launch_height := 0.0
var height := 0.0
var vertical_speed := 0.0
var heading := Vector2.RIGHT
var ext_force := Vector2.ZERO
var move_input := Vector2.ZERO
var jump_buffer := 0.0
var chant := {}
var chant_dmg := 0.0
var flash := 0.0
var hurt_flash := 0.0
var anim_t := 0.0
var spawn_pos := Vector2.ZERO
var burn_tick := 0.0
var walk_phase := 0.0
var invincible := false
var impact_cd := 0.0
var apprentice_sprite: Sprite2D
var cast_recovery := 0.0


func setup(w, player: bool) -> void:
	world = w
	is_player = player
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	var cs := CollisionShape2D.new()
	var footprint := CircleShape2D.new()
	footprint.radius = SIZE.x / 2.0
	cs.shape = footprint
	add_child(cs)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	height = world.ground_height(global_position)
	spawn_pos = global_position
	if player:
		apprentice_sprite = Sprite2D.new()
		apprentice_sprite.texture = APPRENTICE_SHEET
		apprentice_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		apprentice_sprite.hframes = 10
		apprentice_sprite.vframes = 4
		apprentice_sprite.centered = false
		apprentice_sprite.offset = -APPRENTICE_FEET
		apprentice_sprite.scale = Vector2.ONE * ART_SCALE
		var state_material := ShaderMaterial.new()
		state_material.shader = STATE_SHADER
		apprentice_sprite.material = state_material
		add_child(apprentice_sprite)
		_update_apprentice_art()
	else:
		robe = Color(0.72, 0.18, 0.22)
		trim = Color(0.95, 0.8, 0.5)
		heading = Vector2.LEFT
		apprentice_sprite = Sprite2D.new()
		apprentice_sprite.texture = MENTOR_SHEET
		apprentice_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		apprentice_sprite.hframes = 2
		apprentice_sprite.vframes = 4
		apprentice_sprite.centered = false
		apprentice_sprite.offset = -APPRENTICE_FEET
		apprentice_sprite.scale = Vector2.ONE * ART_SCALE
		var npc_material := ShaderMaterial.new()
		npc_material.shader = STATE_SHADER
		apprentice_sprite.material = npc_material
		add_child(apprentice_sprite)
		_update_apprentice_art()


# ------------------------------------------------------------------ entity API
func heft() -> float:
	var m := 30.0
	m *= {"caro": 1.0, "charta": 0.3, "lignum": 0.7, "glacies": 1.0, "lapis": 3.0, "ferrum": 2.0}[substance]
	if quals.has("gravis"):
		m *= 4.0
	if quals.has("levis"):
		m *= 0.25
	return m


func has_q(q: String) -> bool:
	return quals.has(q)


func is_fixed() -> bool:
	return quals.has("gelidus") or substance == "lapis"


func get_rect() -> Rect2:
	return Rect2(global_position - SIZE / 2.0, SIZE)


func can_act() -> bool:
	return alive and substance != "lapis"


func can_move() -> bool:
	return can_act() and not quals.has("gelidus")


func staff_tip() -> Vector2:
	return draw_position() + _staff_offset()


func _staff_offset() -> Vector2:
	if is_player:
		return _apprentice_staff_tip()
	return Vector2(-16, -18) if heading.y >= 0.0 else Vector2(16, -18)


func draw_position() -> Vector2:
	var lift: float = world.height_offset(global_position, height)
	return global_position - Vector2(0, lift)


func draw_bounds() -> Rect2:
	if is_player:
		return Rect2(draw_position() - Vector2(24, 65), Vector2(48, 68))
	return Rect2(draw_position() - Vector2(22, 39), Vector2(44, 55))


func start_levitate(goal: Vector2, duration: float, strength: float) -> void:
	if is_fixed():
		return
	lev_time = duration
	glide_time = 0.0
	thrown_time = 0.0
	lev_goal = goal
	lev_guided = goal.distance_to(global_position) > 4.0
	lev_height = maxf(height, maxf(world.ground_height(goal), 0.0)) + 59.0
	lev_strength = strength


func start_glide(goal: Vector2, strength: float) -> void:
	if is_fixed():
		return
	lev_time = 0.0
	thrown_time = 0.0
	glide_time = 3.5
	glide_goal = goal
	glide_strength = strength
	glide_height = maxf(height, maxf(world.ground_height(goal), 0.0)) + 12.0


func launch(vel: Vector2, duration: float = 0.45) -> void:
	if is_fixed():
		return
	lev_time = 0.0
	glide_time = 0.0
	thrown_time = duration
	launch_velocity = vel
	launch_height = maxf(height, maxf(world.ground_height(global_position), 0.0) + 29.0)
	velocity = vel
	_look_at(vel)


func apply_material(m: String) -> void:
	if m == "caro":
		return
	if m == "glacies" and quals.has("ardens"):
		quals.erase("ardens")
		world.fx.text(global_position + Vector2(0, -40), "冰火相消", Color(0.9, 0.95, 1))
		return
	substance = m
	mat_time = Lex.WIZ_DURATION
	if m == "ferrum" or m == "lapis":
		quals.erase("ardens")
	if m == "lapis":
		_interrupt("被石化")
	world.fx.burst(global_position, Color(1, 0.8, 0.4), 14, 100.0)


func apply_kind(_k: String) -> void:
	world.fx.text(global_position + Vector2(0, -44), "巫师的形体抗拒变形", Color(1, 0.8, 0.6))


func add_q(q: String) -> void:
	match q:
		"ardens":
			if quals.has("gelidus"):
				quals.erase("gelidus")
				world.fx.text(global_position + Vector2(0, -40), "冰火相消", Color(0.9, 0.95, 1))
				return
			if substance == "ferrum" or substance == "lapis":
				world.fx.text(global_position + Vector2(0, -40), "不受火焰影响", Color(1, 0.8, 0.6))
				return
			if substance == "glacies":
				substance = "caro"
				mat_time = 0.0
				take_damage(10.0, null)
				world.fx.burst(global_position, Color(0.8, 0.9, 1), 18, 120.0)
				return
		"gelidus":
			if quals.has("ardens"):
				quals.erase("ardens")
				world.fx.text(global_position + Vector2(0, -40), "冰火相消", Color(0.9, 0.95, 1))
				return
			velocity = Vector2.ZERO
			lev_time = 0.0
			glide_time = 0.0
		"gravis":
			if quals.has("levis"):
				quals.erase("levis")
				return
		"levis":
			if quals.has("gravis"):
				quals.erase("gravis")
				return
	quals[q] = Lex.WIZ_DURATION


func remove_q(q: String) -> void:
	quals.erase(q)


func dispel() -> void:
	quals.clear()
	substance = "caro"
	mat_time = 0.0
	lev_time = 0.0
	glide_time = 0.0


func ignite() -> void:
	if not quals.has("ardens"):
		add_q("ardens")
	elif quals.has("ardens"):
		quals["ardens"] = Lex.WIZ_DURATION


func take_damage(d: float, _src) -> void:
	if not alive or d <= 0.0 or invincible:
		return
	if substance == "lapis":
		world.fx.text(global_position + Vector2(0, -40), "石化免伤", Color(0.8, 0.8, 0.85))
		return
	hp -= d
	hurt_flash = 0.4
	world.fx.text(global_position + Vector2(randf_range(-10, 10), -44), "-%d" % int(ceil(d)), Color(1, 0.4, 0.35))
	world.shake(minf(12.0, d * 0.5))
	Sfx.play("hurt")
	if not chant.is_empty():
		chant_dmg += d
		if chant_dmg >= 8.0:
			_interrupt("吟唱被打断")
	if hp <= 0.0:
		hp = 0.0
		alive = false
		if apprentice_sprite != null:
			apprentice_sprite.hide()
		chant = {}
		died.emit(self)


func _interrupt(msg: String) -> void:
	if chant.is_empty():
		return
	chant = {}
	world.fx.text(global_position + Vector2(0, -60), msg, Color(1, 0.7, 0.5))
	cast_failed.emit(self, msg)


# ------------------------------------------------------------------ casting
func chant_time(parsed: Dictionary) -> float:
	return 0.25 + 0.07 * parsed["tokens"].size()


func begin_cast(text: String, parsed: Dictionary, hic: Vector2) -> String:
	if not alive:
		return "……"
	if not chant.is_empty():
		return "正在吟唱上一句咒语"
	if not can_act():
		return "你被石化了，无法施法"
	if not parsed.get("ok", false):
		return "咒语不完整"
	var p := Magic.plan(parsed["ast"], world, self, hic)
	if not p["ok"]:
		return p["msg"]
	if mana < p["cost"]:
		return "法力不足（需要 %.1f）" % p["cost"]
	chant = {"text": text, "parsed": parsed, "hic": hic, "t": 0.0, "total": chant_time(parsed)}
	cast_recovery = 0.0
	chant_dmg = 0.0
	_look_at(hic - global_position)
	Sfx.play("chant")
	return ""


func _finish_cast() -> void:
	var c := chant
	chant = {}
	var p := Magic.plan(c["parsed"]["ast"], world, self, c["hic"])
	if not p["ok"]:
		world.fx.text(global_position + Vector2(0, -60), p["msg"], Color(1, 0.7, 0.5))
		cast_failed.emit(self, p["msg"])
		return
	if mana < p["cost"]:
		world.fx.text(global_position + Vector2(0, -60), "法力不足", Color(1, 0.7, 0.5))
		cast_failed.emit(self, "法力不足")
		return
	mana -= p["cost"]
	cast_recovery = 0.16
	Magic.execute(p, world, self)
	cast_finished.emit(self, c["text"], p)


# ------------------------------------------------------------------ simulation
func _physics_process(delta: float) -> void:
	if not alive:
		return
	anim_t += delta
	flash = maxf(0.0, flash - delta * 2.0)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	cast_recovery = maxf(0.0, cast_recovery - delta)
	impact_cd = maxf(0.0, impact_cd - delta)
	mana = minf(max_mana, mana + mana_regen * delta)
	if not chant.is_empty():
		chant["t"] += delta
		if chant["t"] >= chant["total"]:
			_finish_cast()
	for q in quals.keys():
		quals[q] -= delta
		if quals[q] <= 0.0:
			quals.erase(q)
	if mat_time > 0.0:
		mat_time -= delta
		if mat_time <= 0.0:
			substance = "caro"
	if quals.has("ardens"):
		burn_tick += delta
		if burn_tick >= 0.5:
			burn_tick = 0.0
			var mult: float = {"charta": 2.0, "lignum": 1.5}.get(substance, 1.0)
			take_damage(2.5 * mult, null)

	var magnet := ext_force / heft()
	ext_force = Vector2.ZERO
	if can_move():
		_move_on_floor_plan(delta, magnet)
	else:
		velocity = Vector2.ZERO
		if substance == "lapis":
			_fall(delta)
	_update_apprentice_art()
	queue_redraw()


func _move_on_floor_plan(delta: float, magnet: Vector2) -> void:
	var support: float = world.support_height(global_position, height)
	var grounded := height <= support + 1.0 and support >= 0.0
	jump_buffer = maxf(0.0, jump_buffer - delta)
	if jump_buffer > 0.0 and grounded and lev_time <= 0.0 and thrown_time <= 0.0:
		var multiplier: float = 1.2 if has_q("levis") else (0.82 if has_q("gravis") or substance == "ferrum" else 1.0)
		vertical_speed = JUMP * multiplier
		if magnet.length() > 210.0:
			vertical_speed += 152.0
		jump_buffer = 0.0
		Sfx.play("jump")

	var speed := RUN * minf(1.12, sqrt(30.0 / heft()))
	var desired := move_input.normalized() * speed
	if not move_input.is_zero_approx() and chant.is_empty():
		_look_at(move_input)
	if lev_time > 0.0:
		lev_time = maxf(0.0, lev_time - delta)
		height = move_toward(height, lev_height, 205.0 * lev_strength * delta)
		vertical_speed = 0.0
		if lev_guided:
			desired += (lev_goal - global_position).limit_length(140.0) * lev_strength
	elif thrown_time > 0.0:
		thrown_time = maxf(0.0, thrown_time - delta)
		desired = launch_velocity
		height = maxf(height, launch_height)
		vertical_speed = 0.0
	elif glide_time > 0.0:
		glide_time = maxf(0.0, glide_time - delta)
		var to_goal := glide_goal - global_position
		desired = (to_goal * 4.0).limit_length(310.0 * glide_strength)
		height = move_toward(height, glide_height, 185.0 * delta)
		if to_goal.length() < 7.0:
			glide_time = 0.0
	else:
		_fall(delta)

	var accel := 2100.0 if substance != "glacies" else 420.0
	if thrown_time > 0.0:
		velocity = desired
	else:
		velocity = velocity.move_toward(desired, accel * delta)
		velocity = (velocity + magnet * delta).limit_length(520.0)
	var grounded_collision := height - maxf(0.0, world.ground_height(global_position)) < 12.0
	# A wizard above a crate cannot push it with their floor footprint.
	set_collision_mask_value(2, grounded_collision)
	set_collision_layer_value(3, grounded_collision)
	_restrict_steps(delta)
	if move_and_slide() and thrown_time > 0.0:
		thrown_time = 0.0
	if velocity.length_squared() > 80.0 and grounded:
		walk_phase += delta * velocity.length() * 0.065
	if height < -34.0:
		_respawn()


func _fall(delta: float) -> void:
	var support: float = world.support_height(global_position, height)
	if height <= support + 0.1 and vertical_speed <= 0.0:
		height = support
		vertical_speed = 0.0
		return
	vertical_speed -= FALL_ACCEL * delta
	height = maxf(support, height + vertical_speed * delta)
	if height <= support:
		vertical_speed = 0.0


func _restrict_steps(delta: float) -> void:
	var step := velocity * delta
	if world.can_cross(global_position + step, height):
		return
	if world.can_cross(global_position + Vector2(step.x, 0), height):
		velocity.y = 0.0
	elif world.can_cross(global_position + Vector2(0, step.y), height):
		velocity.x = 0.0
	else:
		velocity = Vector2.ZERO


func _respawn() -> void:
	world.fx.burst(global_position, Color(0.62, 0.82, 1), 18, 120.0)
	global_position = spawn_pos
	velocity = Vector2.ZERO
	height = world.ground_height(spawn_pos)
	vertical_speed = 0.0
	lev_time = 0.0
	thrown_time = 0.0


func _look_at(direction: Vector2) -> void:
	if direction.is_zero_approx():
		return
	if absf(direction.x) >= absf(direction.y):
		heading = Vector2(signf(direction.x), 0)
	else:
		heading = Vector2(0, signf(direction.y))


# ------------------------------------------------------------------ drawing
func _robe_color() -> Color:
	match substance:
		"ferrum": return Color(0.5, 0.55, 0.65)
		"lapis": return Color(0.55, 0.55, 0.58)
		"glacies": return Color(0.6, 0.88, 1.0, 0.85)
		"charta": return Color(0.92, 0.88, 0.75)
		"lignum": return Color(0.6, 0.42, 0.24)
	return robe


const Art = preload("res://scripts/world/academy_art.gd")
const UI = preload("res://scripts/ui/academy_ui.gd")

func _draw() -> void:
	if not alive:return
	draw_texture_rect(Art.texture("shadow"),Rect2(-32,-32,64,64),false,Color(1,1,1,0.35))
	var lift: float = global_position.y-draw_position().y
	draw_set_transform(Vector2(0,-lift).snapped(Vector2(2,2)))
	if has_q("gelidus"):
		draw_texture_rect(Art.texture("frost"),Rect2(-32,-48,64,64),false)
	if has_q("ardens"):
		draw_texture_rect(Art.flame(anim_t),Rect2(-16,-44,32,64),false)
	if has_q("magnes"):
		for i in 3:
			var phase := anim_t*2+i*TAU/3
			var point := Vector2(cos(phase)*25,sin(phase)*10-20).snapped(Vector2(2,2))
			draw_texture(UI.icon("spark"),point-Vector2(16,16),Color(1,1,1,0.7))
	if not chant.is_empty():
		var ratio := clampf(chant.t/chant.total,0,1)
		var words: PackedStringArray = chant.text.split(" ",false)
		var shown := " ".join(words.slice(0,int(ceil(words.size()*ratio))))
		var width := minf(440,Game.font_rune.get_string_size(chant.text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+28)
		var top := -98.0
		draw_style_box(UI.skin("panel",8),Rect2(-width/2,top,width,34))
		draw_string(Game.font_rune,Vector2(-width/2+14,top+22),shown,HORIZONTAL_ALIGNMENT_LEFT,width-28,15,Color("#8ad3ce"))
	draw_set_transform(Vector2.ZERO)


func _update_apprentice_art() -> void:
	var frame := _apprentice_frame() if is_player else (int(walk_phase*2)%2 if velocity.length_squared()>90 else int(fmod(anim_t,1.8)>1.3))
	apprentice_sprite.frame_coords = Vector2i(frame, _apprentice_direction())
	apprentice_sprite.position = draw_position().snapped(Vector2.ONE * ART_SCALE) - global_position
	var tint := Color.WHITE if substance == "caro" else _robe_color().lightened(0.4)
	if has_q("gelidus"):
		tint = tint.lerp(Color("#81d3e8"), 0.55)
	apprentice_sprite.modulate = tint
	var state_material := apprentice_sprite.material as ShaderMaterial
	state_material.set_shader_parameter("frost", 1.0 if has_q("gelidus") else 0.0)
	state_material.set_shader_parameter("hurt", minf(1.0, hurt_flash * 2.0))
	state_material.set_shader_parameter("casting", 0.0 if chant.is_empty() else 1.0)


func _apprentice_direction() -> int:
	if heading.x < 0.0:
		return 1
	if heading.x > 0.0:
		return 2
	return 3 if heading.y < 0.0 else 0


func _apprentice_frame() -> int:
	if hurt_flash > 0.18:
		return 8
	if not chant.is_empty():
		return 7 if chant["t"] >= chant["total"] * 0.72 else 6
	if cast_recovery > 0.0:
		return 7
	if height - world.ground_height(global_position) > 4.0:
		return 9
	if velocity.length_squared() > 90.0:
		return 2 + posmod(int(walk_phase * 4.0 / TAU), 4)
	return 1 if fmod(anim_t, 1.6) > 1.16 else 0


func _apprentice_staff_tip() -> Vector2:
	var direction := _apprentice_direction()
	var frame := _apprentice_frame()
	var tip: Vector2 = STAFF_PIXELS[direction]
	if frame == 6:
		tip += Vector2(2 if direction == 1 else -2, -3)
	if frame == 7:
		tip += Vector2(-4 if direction == 1 else 4, 2)
	tip.y += POSE_HEIGHT[frame]
	var snap := draw_position().snapped(Vector2.ONE * ART_SCALE) - draw_position()
	return (tip - APPRENTICE_FEET) * ART_SCALE + snap
