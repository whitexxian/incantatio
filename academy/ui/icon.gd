extends Control
## Line glyphs authored on a 24-unit box and drawn at any size.
const Kit = preload("res://academy/ui/ui_kit.gd")
const SHAPES := {
	"menu":[[5,7,19,7],[5,12,19,12],[5,17,19,17]],
	"quill":[[5,20,8,13,13,7,20,4,18,11,12,16,5,20],[5,20,16,8]],
	"book":[[3,6,3,18,12,20,21,18,21,6,12,8,3,6],[12,8,12,20]],
	"wand":[[4,20,15,9],[18,2,18,10],[14,6,22,6]],
	"hand":[[8,21,6,14,6,9,8,9,8,5,10,5,10,4,12,4,12,5,14,5,14,7,16,7,16,13,18,10,20,11,16,21,8,21]],
	"close":[[6,6,18,18],[18,6,6,18]],
	"check":[[5,12,10,17,19,7]],
	"lock":[[6,11,18,11,18,20,6,20,6,11],[8,11,8,8,10,5,14,5,16,8,16,11]],
	"diamond":[[12,4,20,12,12,20,4,12,12,4]],
	"next":[[9,6,15,12,9,18]],
	"down":[[6,9,12,15,18,9]]}
var shape := "menu"
var tint := Color.WHITE:
	set(value):
		tint = value
		queue_redraw()
var filled := false:
	set(value):
		filled = value
		queue_redraw()

func _init(name_ := "menu", size_ := 24.0, color := Kit.TEXT) -> void:
	shape = name_
	tint = color
	custom_minimum_size = Vector2(size_,size_)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var unit := minf(size.x,size.y)/24.0
	var origin := (size-Vector2(24,24)*unit)/2
	for path in SHAPES.get(shape,[]):
		var points := PackedVector2Array()
		for i in range(0,path.size(),2):points.append(origin+Vector2(path[i],path[i+1])*unit)
		if filled and points.size() > 3:draw_colored_polygon(points.slice(0,points.size()-1),tint)
		draw_polyline(points,tint,maxf(1.5,unit*1.7),true)
