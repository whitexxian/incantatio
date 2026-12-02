extends Node2D
## A composable visual event, driven by resolved spell semantics.

var age := 0.0
var tint := Color("#d7b9f4")
var verb := ""
var start := Vector2.ZERO
var finish := Vector2.ZERO

const UI = preload("res://scripts/ui/academy_ui.gd")

func _process(delta: float) -> void:
	age+=delta
	if age>0.65:queue_free()
	queue_redraw()

func _draw() -> void:
	var alpha := maxf(0.0,1.0-age/0.65)
	var texture: AtlasTexture = UI.atlas("spark").duplicate()
	texture.region = Rect2(texture.region.position+Vector2(28,28),Vector2(10,10))
	for i in 6:
		var phase := age*4+i*TAU/6
		var distance := 12+age*32
		var at := finish+Vector2(cos(phase),sin(phase)*0.5)*distance
		draw_texture(texture,(at-Vector2(5,5)).snapped(Vector2(2,2)),Color(1,1,1,alpha))
	if verb in ["leva","trahe","iace"]:
		for i in 4:
			var at := start.lerp(finish,clampf(age*4-i*0.1,0,1))
			draw_texture(texture,(at-Vector2(5,5)).snapped(Vector2(2,2)),Color(1,1,1,alpha))
