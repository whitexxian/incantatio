extends "res://academy/ui/frame.gd"
## Academy guide: the real floor plan (north up) beside a list of every room.
const Icon = preload("res://academy/ui/icon.gd")
const Topology = preload("res://academy/topology.gd")
var plan: Plan

func _init(academy = null) -> void:
	super._init("学院导览")
	if academy == null:return
	plan = Plan.new()
	plan.size = Vector2(300,body.size.y)
	plan.halls = academy._regions()
	plan.player = Vector2(academy.player_view.position.x,academy.player_view.position.z)
	body.add_child(plan)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(332,0)
	grid.add_theme_constant_override("h_separation",16)
	grid.add_theme_constant_override("v_separation",2)
	body.add_child(grid)
	var order: Array = Levels.order().filter(func(id):return academy.descriptors.has(id))
	if academy.descriptors.has("lab") and not "lab" in order:order.append("lab")
	var waterworks: Array = academy.chapter.ORDER if academy.chapter != null and Game.is_done("d3") else []
	order.append_array(waterworks)
	for i in order.size():
		var id: String = order[i]
		var desc: Dictionary = academy.descriptors[id]
		var state := "here" if academy.current_id == id else "done" if Game.is_done(id) else "open" if Game.is_unlocked(id) else "sealed"
		var tag := "abcdefgh"[waterworks.find(id)] if id in waterworks else str(i+1) if id != "lab" else "实"
		plan.rooms.append({"id":id,"rect":Rect2(desc.origin.x,desc.origin.z,desc.get("width",16.0),desc.get("depth",6.5)),"state":state,"tag":tag})
		var row := PanelContainer.new()
		row.custom_minimum_size = Vector2(354,34 if not waterworks.is_empty() else 38)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.add_theme_stylebox_override("panel",Kit.flat(Color(Kit.LINE,0.14) if state == "here" else Color.TRANSPARENT,8,Color.TRANSPARENT,0,6))
		row.mouse_entered.connect(func():
			plan.highlight = id
			plan.queue_redraw())
		row.mouse_exited.connect(func():
			plan.highlight = ""
			plan.queue_redraw())
		grid.add_child(row)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation",10)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)
		var number := Kit.label(tag,14,Plan.tint(state))
		number.custom_minimum_size.x = 22
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_child(number)
		var title := Kit.label(str(academy.models[id].level.title),16,Kit.FAINT if state == "sealed" else Kit.GOLD if state == "here" else Kit.TEXT)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.clip_text = true
		line.add_child(title)
		if state == "sealed":line.add_child(Icon.new("lock",16,Kit.FAINT))
		elif state == "done":line.add_child(Icon.new("check",16,Kit.TEAL))
		else:line.add_child(Kit.label("所在" if state == "here" else "开放",13,Plan.tint(state)))
	var note := Kit.label("研习室从南门进入，完成上一项课程后下一间解除封印。第二课高台另通北侧回廊。",13,Kit.MUTED)
	note.position = Vector2(332,body.size.y-24)
	note.size = Vector2(body.size.x-332,24)
	body.add_child(note)

class Plan extends Control:
	const Kit = preload("res://academy/ui/ui_kit.gd")
	var halls: Array = []
	var rooms: Array = []
	var player := Vector2.ZERO
	var highlight := ""
	static func tint(state: String) -> Color:
		return {"here":Kit.GOLD,"done":Kit.TEAL,"open":Kit.TEXT}.get(state,Kit.FAINT)
	func _draw() -> void:
		var bounds := Rect2()
		var first := true
		var metres: Array = []
		for hall in halls:metres.append(Rect2(hall.position/80.0,hall.size/80.0))
		for rect in metres+rooms.map(func(room):return room.rect):
			bounds = rect if first else bounds.merge(rect)
			first = false
		if first:return
		var unit := minf((size.x-16)/bounds.size.x,(size.y-16)/bounds.size.y)
		var offset := (size-bounds.size*unit)/2-bounds.position*unit
		for rect in metres:draw_rect(Rect2(rect.position*unit+offset,rect.size*unit),Color(1,1,1,0.07))
		for room in rooms:
			var rect := Rect2(room.rect.position*unit+offset,room.rect.size*unit).grow(-1.5)
			var color: Color = tint(room.state)
			var hot: bool = highlight == room.id
			draw_style_box(Kit.flat(Color(color,0.34 if hot else 0.2 if room.state in ["here","done"] else 0.08),3,Color(color,1.0 if hot or room.state == "here" else 0.55),1),rect)
			var font := Kit.font()
			var width := font.get_string_size(room.tag,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
			draw_string(font,rect.get_center()+Vector2(-width/2,4.5),room.tag,HORIZONTAL_ALIGNMENT_LEFT,-1,12,color)
		var spot := player*unit+offset
		draw_circle(spot,6,Color(Kit.INK,0.9))
		draw_circle(spot,3.5,Kit.GOLD)
		draw_arc(spot,6,0,TAU,24,Kit.GOLD,1.2,true)
