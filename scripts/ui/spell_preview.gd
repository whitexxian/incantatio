extends Node2D
## Pixel marks represent the authoritative plan; all explanations live in the HUD.
const UI = preload("res://scripts/ui/academy_ui.gd")
const MOVE_VERBS := ["leva","trahe","iace"]
var scene

func _ready() -> void:
	z_index = 40

func _process(_delta: float) -> void:
	if scene.adventure_hud==null:return
	var text := ""
	if scene.active and not scene.composer.visible and scene.wand_drawn:
		var point: Vector2 = scene._aim_point()
		if Rect2(0,0,World.W,World.H).has_point(point):
			var plan: Dictionary = scene.preview
			var entity = scene.world.entity_at(point) if plan.is_empty() else plan.targets[0] if not plan.get("targets",[]).is_empty() else null
			if entity!=null:
				var name: String = entity.display_name if entity.is_wizard else Lex.KIND_ZH.get(entity.kind,entity.kind)
				text = "%s · %s · 质量 %s"%[name,Lex.MAT_ZH.get(entity.substance,""),str(snappedf(entity.heft(),0.1))]
				if not entity.is_wizard and entity.anchored:text += " · 固定"
				if plan.get("targets",[]).size()>1:text += " · %d 个目标"%plan.targets.size()
			elif plan.get("verb","")=="crea":text = "造物位置"
	scene.adventure_hud.show_target(text)
	queue_redraw()

func _mark(kind: String,point: Vector2) -> void:
	var position := (point-Vector2(32,32)).snapped(Vector2(2,2))
	draw_texture(UI.atlas(kind),position)

func _draw() -> void:
	if scene.world==null or not scene.active or scene.composer.visible or not scene.wand_drawn:return
	var point: Vector2 = scene._aim_point()
	if not Rect2(0,0,World.W,World.H).has_point(point):return
	var world: World = scene.world
	var plan: Dictionary = scene.preview
	if plan.is_empty():
		var inspected = world.entity_at(point)
		_mark("target" if inspected!=null else "cursor",inspected.draw_bounds().get_center() if inspected!=null else point)
		return
	if not Magic.preview_warning(plan).is_empty() or world.player.mana<plan.cost:
		_mark("failure",point)
		return
	if plan.verb=="crea":
		_mark("destination",plan.pos)
		return
	for i in plan.targets.size():
		var entity = plan.targets[i]
		var origin: Vector2 = entity.draw_bounds().get_center()
		_mark("target",origin)
		if plan.verb in MOVE_VERBS:
			if not Magic.motion_obstruction(entity).is_empty():
				_mark("failure",origin)
				continue
			var goal := Magic.goal_for(plan,entity,world.player,i,plan.targets.size())
			if goal.distance_to(entity.global_position)>16:
				_mark("destination",goal)
				_flow(origin,goal,world.t)
	if plan.anchor_ent!=null and not plan.anchor_ent in plan.targets:
		_mark("cursor",plan.anchor_ent.draw_bounds().get_center())

func _flow(start: Vector2,finish: Vector2,time: float) -> void:
	if start.distance_to(finish)<32:return
	var texture: AtlasTexture = UI.atlas("spark").duplicate()
	texture.region = Rect2(texture.region.position+Vector2(28,28),Vector2(10,10))
	for i in 4:
		var ratio := fposmod(time*0.65+i/4.0,1.0)
		var point := start.lerp(finish,ratio)
		point.y -= sin(ratio*PI)*12
		draw_texture(texture,(point-Vector2(5,5)).snapped(Vector2(2,2)),Color(1,1,1,0.7))
