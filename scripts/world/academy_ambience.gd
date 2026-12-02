extends Node2D
## Reusable dust motes and restrained lamp breathing, independent of world simulation.

var clock := 0.0
var lamps: Array[Sprite2D] = []

func _ready() -> void:
	for item in get_node("FloorDetails").get_children():
		if str(item.name).begins_with("SconceLight"):
			lamps.append(item)
	var dust := CPUParticles2D.new()
	dust.position = Vector2(640, 180)
	dust.amount = 22
	dust.lifetime = 8
	dust.preprocess = 8
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(470, 85)
	dust.direction = Vector2(0.8, -0.3)
	dust.spread = 20
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 2
	dust.initial_velocity_max = 5
	dust.scale_amount_min = 1
	dust.scale_amount_max = 2
	dust.color = Color(0.9, 0.77, 0.6, 0.24)
	add_child(dust)

func _process(delta: float) -> void:
	clock += delta
	for index in lamps.size():
		lamps[index].modulate.a = 0.84 + sin(clock * 2.1 + index * 1.8) * 0.1
