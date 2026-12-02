class_name FxLayer
extends Node2D
## Lightweight particle / floating text / beam renderer.

var parts: Array = []
var texts: Array = []
var beams: Array = []
var rings: Array = []
const SpellEffect = preload("res://scripts/world/spell_effect.gd")


func spell_event(plan: Dictionary, caster) -> void:
	var endpoints: Array = plan["targets"]
	if plan["verb"] == "crea":
		var effect := SpellEffect.new()
		effect.start = caster.staff_tip()
		effect.finish = plan["pos"]
		effect.verb = "crea"
		effect.tint = Color("#e7c997")
		add_child(effect)
	for target in endpoints:
		if not is_instance_valid(target) or not target.alive:
			continue
		var effect := SpellEffect.new()
		effect.start = caster.staff_tip()
		effect.finish = target.draw_position()
		effect.verb = plan["verb"]
		effect.tint = Color("#b6dce6") if target.has_q("gelidus") else Color("#dfc4ef")
		add_child(effect)


func _ready() -> void:
	z_index = 50


func burst(pos: Vector2, col: Color, n: int, spd: float, grav: float = 200.0, size: float = 2.5) -> void:
	for i in n:
		var a := randf() * TAU
		var v := Vector2(cos(a), sin(a)) * spd * randf_range(0.3, 1.0)
		parts.append({"p": pos, "v": v, "l": randf_range(0.4, 0.9), "m": 0.9, "c": col, "s": size * randf_range(0.6, 1.3), "g": grav})


func smoke(pos: Vector2, col: Color, n: int) -> void:
	for i in n:
		parts.append({"p": pos + Vector2(randf_range(-10, 10), randf_range(-6, 6)), "v": Vector2(randf_range(-20, 20), randf_range(-70, -30)),
			"l": randf_range(0.7, 1.4), "m": 1.4, "c": col, "s": randf_range(4, 8), "g": -10.0})


func text(pos: Vector2, s: String, col: Color) -> void:
	texts.append({"p": pos, "s": s, "c": col, "l": 1.4})


func beam(a: Vector2, b: Vector2, col: Color) -> void:
	beams.append({"a": a, "b": b, "c": col, "l": 0.45})
	rings.append({"p": b, "c": col, "l": 0.5, "r": 6.0})


func ring(p: Vector2, col: Color, r: float = 8.0) -> void:
	rings.append({"p": p, "c": col, "l": 0.6, "r": r})


func _process(delta: float) -> void:
	for p in parts:
		p["l"] -= delta
		var v: Vector2 = p["v"]
		v.y += p["g"] * delta
		p["v"] = v
		p["p"] = p["p"] + v * delta
	parts = parts.filter(func(p): return p["l"] > 0.0)
	for t in texts:
		t["l"] -= delta
		t["p"] = t["p"] + Vector2(0, -28.0 * delta)
	texts = texts.filter(func(t): return t["l"] > 0.0)
	for b in beams:
		b["l"] -= delta
	beams = beams.filter(func(b): return b["l"] > 0.0)
	for r in rings:
		r["l"] -= delta
		r["r"] += 70.0 * delta
	rings = rings.filter(func(r): return r["l"] > 0.0)
	queue_redraw()


const Art = preload("res://scripts/world/academy_art.gd")
const UI = preload("res://scripts/ui/academy_ui.gd")

func _mote(at: Vector2,alpha: float) -> void:
	var texture: AtlasTexture = Art.texture("mote").duplicate()
	texture.region = Rect2(texture.region.position+Vector2(12,12),Vector2(8,8))
	draw_texture_rect(texture,Rect2((at-Vector2(8,8)).snapped(Vector2(2,2)),Vector2(16,16)),false,Color(1,1,1,alpha))

func _draw() -> void:
	for b in beams:
		for i in 7:
			var ratio := fposmod((1-b.l/0.45)+i/7.0,1.0)
			_mote(b.a.lerp(b.b,ratio),b.l/0.45)
	for r in rings:
		for i in 6:
			var angle := i*TAU/6
			_mote(r.p+Vector2(cos(angle),sin(angle)*0.5)*r.r,r.l/0.6)
	for p in parts:
		_mote(p.p,clampf(p.l/p.m,0,1))
	var font: Font = Game.font_ui
	for t in texts:
		var s: String = t["s"]
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var c4: Color = t["c"]
		var al := clampf(t["l"] / 0.5, 0, 1)
		draw_string_outline(font, t["p"] - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0.05, 0.03, 0.08, al))
		draw_string(font, t["p"] - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(c4.r, c4.g, c4.b, al))
