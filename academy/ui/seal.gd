extends Control
## One connected bindrune per spell. Tokens keep their order: they alternate right and
## left of a shared spine from crown to base; a ninth and later token hang from two
## outer rails joined by the crown. Components come from assets/ui/runes/build_seals.py.
const Kit = preload("res://academy/ui/ui_kit.gd")
var spell := "":
	set(value):
		spell = value
		queue_redraw()
var ink := Color.WHITE:
	set(value):
		ink = value
		queue_redraw()

func _init(size_ := 40.0) -> void:
	ink = Kit.GOLD
	custom_minimum_size = Vector2(size_,size_)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Strokes as [points, is_verb, weight]; also the contract checked by the seal test.
static func layout(spell_: String, box: Vector2) -> Array:
	var tokens := spell_.split(" ",false)
	var count := mini(tokens.size(),16)
	var strokes: Array = []
	if count == 0:return strokes
	var rows := ceili(mini(count,8)/2.0)
	var span := maxi(rows,2)
	var outer_right := ceili(maxi(0,count-8)/2.0)
	var outer_left := maxi(0,count-8)/2
	var unit := minf(box.x/(32.0 if count > 8 else 16.0),box.y/(span*8.0+2.0))
	var centre := box/2
	var top := centre.y-span*4.0*unit
	var bottom := top+span*8.0*unit
	strokes.append([PackedVector2Array([Vector2(centre.x,top),Vector2(centre.x,bottom)]),false,1.5])
	for y in [top,bottom]:strokes.append([PackedVector2Array([Vector2(centre.x-1.5*unit,y),Vector2(centre.x+1.5*unit,y)]),false,1.5])
	if outer_right > 0:
		strokes.append([PackedVector2Array([Vector2(centre.x-(8.0*unit if outer_left > 0 else 0.0),top),Vector2(centre.x+8.0*unit,top)]),false,1.0])
		strokes.append([PackedVector2Array([Vector2(centre.x+8.0*unit,top),Vector2(centre.x+8.0*unit,top+(outer_right*8.0-4.0)*unit)]),false,1.0])
	if outer_left > 0:
		strokes.append([PackedVector2Array([Vector2(centre.x-8.0*unit,top),Vector2(centre.x-8.0*unit,top+(outer_left*8.0-4.0)*unit)]),false,1.0])
	var paths: Dictionary = Kit.seal_paths()
	for i in count:
		var layer := i/8
		var row := (i%8)/2
		var side := 1.0 if i%2 == 0 else -1.0
		var lead := (span-rows)*4.0 if layer == 0 else 0.0
		var origin := Vector2(centre.x+side*layer*8.0*unit,top+(lead+row*8.0+1.0)*unit)
		for path in paths.get(tokens[i],[]):
			var points := PackedVector2Array()
			for point in path:points.append(origin+Vector2(side*point[0],point[1])*unit)
			strokes.append([points,i == 0,1.0])
	return strokes

func _draw() -> void:
	var width := maxf(1.3,minf(size.x,size.y)/30.0)
	for stroke in layout(spell,size):
		draw_polyline(stroke[0],Kit.TEAL if stroke[1] else ink,width*stroke[2],true)
