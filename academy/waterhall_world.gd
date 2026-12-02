extends "res://academy/model_world.gd"
## Independent architectural study. One World2D, original entity scripts and
## spell planner; manifest metres are local to global [36,0,-30]. No ASCII walls.
signal steam_released(rect: Rect2)
const Chapter=preload("res://academy/chapter1.gd")
const PIXELS:=80.0
const STUDY_RANGE:=420.0
var manifest: Dictionary={}
var surfaces: Array=[]
var stairs: Array=[]
var holes: Array=[]
var height_colliders: Array=[]
var spawn_upper:=Vector2.ZERO
var spawn_ground:=Vector2.ZERO
var boss_spawn:=Vector2.ZERO
var encounter_start:=Vector2.ZERO
var event_points: Dictionary={}
var encounter_active:=false
var query_entity
var aim_surface_point:=Vector2.INF
var aim_surface_height:=0.0
var exception_cache: Dictionary={}
var respawn_height:=0.0
var steam_rect:=Rect2(Vector2(8,1.5)*PIXELS,Vector2(16,6.5)*PIXELS)
var encounter_rect:=Rect2(Vector2(9,3)*PIXELS,Vector2(15,6)*PIXELS)

func build_study(description: Dictionary, shared_wizard: Wizard) -> void:
	manifest=description.duplicate(true);shared_player=shared_wizard
	level={"id":"waterhall_study","title":"旧水工库 · 主机房","palette":Levels.PAL[4],"mode":"lesson","boss":true,"cast_range":STUDY_RANGE,"uniform_cast_range":true}
	mode="lesson";palette=level.palette;scene_factor=Vector2.ONE
	# Compatibility data for inherited helpers; never creates walls or topology.
	grid.clear()
	for y in ROWS:grid.append(".".repeat(COLS))
	obj_layer=Node2D.new();add_child(obj_layer)
	fx=FxLayer.new();add_child(fx);cam=Camera2D.new();add_child(cam)
	var bounds:=Rect2(0,0,26*PIXELS,32*PIXELS)
	for entry in manifest.get("surfaces",[]):
		var surface: Dictionary=entry.duplicate(true)
		surface.rect=_metre_rect(entry.rect);surface.height=float(entry.height)*PIXELS
		surfaces.append(surface);bounds=bounds.merge(surface.rect)
	for entry in manifest.get("holes",[]):
		var hole: Dictionary=entry.duplicate(true);hole.rect=_metre_rect(entry.rect)
		hole.bed_height=float(entry.bed_height)*PIXELS;holes.append(hole)
	for entry in manifest.get("stairs",[]):
		var stair: Dictionary=entry.duplicate(true);var path: Array=[]
		for p in entry.path_xyz:path.append(Vector3(float(p[0]),float(p[1]),float(p[2]))*PIXELS)
		stair.path=path;stair.width=float(entry.width)*PIXELS
		stair.riser=float(entry.get("riser_m",.15))*PIXELS;stairs.append(stair)
	room_rect=bounds.grow(2.0)
	for entry in manifest.get("colliders",[]):
		if entry.get("kind","")=="stair_step":continue
		var center: Array=entry.center;var size_: Array=entry.size
		var rect:=Rect2(Vector2(float(center[0])-float(size_[0])/2,float(center[2])-float(size_[2])/2)*PIXELS,Vector2(float(size_[0]),float(size_[2]))*PIXELS)
		_add_height_collider(rect,(float(center[1])-float(size_[1])/2)*PIXELS,(float(center[1])+float(size_[1])/2)*PIXELS,entry)
	_copy_original_event("w3");_copy_original_event("w7")
	# The public tailrace is real selectable static water, not a decorative plane.
	# It has no inlet/fluens source and cannot power either original wheel group.
	for hole in holes:
		if hole.id!="south_tailrace":continue
		var rect: Rect2=hole.rect
		for y in range(floori(rect.position.y/T),ceili(rect.end.y/T)):
			for x in range(floori(rect.position.x/T),ceili(rect.end.x/T)):
				var cell:=Vector2i(x,y);var point:=(Vector2(cell)+Vector2(.5,.5))*T
				if not rect.has_point(point):continue
				water_cells[cell]=true
				var water=spawn_object("unda","aqua",point,{"anchored":true,"height":0.0})
				water.set_meta("event","return_bridge");water.set_meta("original_id","tailrace:"+str(x)+":"+str(y))
	var anchors: Dictionary=manifest.get("anchors",{})
	spawn_upper=_anchor_xz(anchors.get("west_upper_door",[0,2.4,3]))
	spawn_ground=_anchor_xz(anchors.get("west_ground_entry",[0,0,12]))
	boss_spawn=_anchor_xz(anchors.get("boss",[20.25,0,5.25]))
	encounter_start=_anchor_xz(anchors.get("player_encounter_start",[10.25,0,5.25]))
	event_points["w7"]=Rect2(boss_spawn-Vector2(24,24),Vector2(48,48))
	# Original public bridge release fork: never the unsafe earlier Z20.3 hint.
	var tether:=Vector2(14,18.7)*PIXELS
	var rope=spawn_object("funis","lignum",tether,{"anchored":true,"height":82.0})
	rope.set_meta("event","return_bridge");rope.set_meta("original_id","public_bridge_rope")
	bridges.append({"rect":Rect2(Vector2(12,21.5)*PIXELS,Vector2(4,3)*PIXELS),"tether":tether,"down":false,"event":"return_bridge"})
	player=shared_wizard
	if player.get_parent()!=obj_layer:
		if player.get_parent():player.reparent(obj_layer)
		else:obj_layer.add_child(player)
	player_spawn=spawn_ground+Vector2(48,0);player.position=player_spawn
	if player.apprentice_sprite==null:player.setup(self,true)
	else:player.world=self;player.spawn_pos=player_spawn
	wizards.append(player);query_entity=player
	if not player.cast_finished.is_connected(_on_study_cast):player.cast_finished.connect(_on_study_cast)
	_refresh_terrain();hide();set_active(false)

static func _metre_rect(value: Array) -> Rect2:
	return Rect2(Vector2(float(value[0]),float(value[1]))*PIXELS,Vector2(float(value[2]),float(value[3]))*PIXELS)

static func _anchor_xz(value: Array) -> Vector2:return Vector2(float(value[0]),float(value[2]))*PIXELS

static func transform_event_point(event: String, old_pixel_point: Vector2) -> Vector2:
	var m:=old_pixel_point/PIXELS
	return (Vector2(.5+m.y,18.0-m.x) if event=="w3" else Vector2(8.0+m.x,1.5+m.y))*PIXELS

static func transform_event_rect(event: String, old: Rect2) -> Rect2:
	var a:=transform_event_point(event,old.position);var b:=transform_event_point(event,old.end)
	return Rect2(Vector2(minf(a.x,b.x),minf(a.y,b.y)),Vector2(absf(a.x-b.x),absf(a.y-b.y)))

func _copy_original_event(event: String) -> void:
	var viewport:=SubViewport.new();viewport.size=Vector2i(2,2);viewport.world_2d=World2D.new();viewport.disable_3d=true
	add_child(viewport)
	var source=load("res://academy/model_world.gd").new();viewport.add_child(source)
	var dummy:=Wizard.new();source.build_model(Chapter.level(event).duplicate(true),dummy)
	var index:=0
	for old in source.objects:
		var options:={"height":old.height,"anchored":old.anchored,"quals":old.quals.keys(),"hp":old.hp_threshold,"conjured":old.conjured}
		var object=spawn_object(old.kind,old.substance,transform_event_point(event,old.position),options)
		object.base_quals=old.base_quals.duplicate();object.life=old.life
		if event=="w3" and object.shape_node.shape is RectangleShape2D:
			object.size=Vector2(old.size.y,old.size.x);object.shape_node.shape.size=object.size
		object.set_meta("event",event);object.set_meta("original_id",event+":"+str(index)+":"+old.kind)
		index+=1
	for old_cell in source.water_cells:
		var cell:=Vector2i((transform_event_point(event,(Vector2(old_cell)+Vector2(.5,.5))*T)/T).floor())
		water_cells[cell]=true
	for old_cell in source.water_sources:
		water_sources.append(Vector2i((transform_event_point(event,(Vector2(old_cell)+Vector2(.5,.5))*T)/T).floor()))
	for old in source.plates:
		var plate: Dictionary=old.duplicate(true);plate.rect=transform_event_rect(event,old.rect);plate.event=event
		if plate.get("socket",false):plate.cell=Vector2i((transform_event_point(event,(Vector2(old.cell)+Vector2(.5,.5))*T)/T).floor())
		plates.append(plate)
	for old in source.gates:
		var rect:=transform_event_rect(event,old.rect)
		var record:=_add_height_collider(rect,0,2.1*PIXELS,{"id":event+"_gate","kind":"gate"})
		gates.append({"rect":rect,"open":0.0,"timer":0.0,"shape":record.shape,"body":record.body,"event":event})
	if source.has_door:event_points[event]=transform_event_rect(event,source.door)
	else:event_points[event]=Rect2(boss_spawn-Vector2(24,24),Vector2(48,48))
	dummy.free();viewport.free()

func _add_height_collider(rect: Rect2, low: float, high: float, entry: Dictionary) -> Dictionary:
	var body:=StaticBody2D.new();body.collision_layer=1;add_child(body)
	var record:={"body":body,"shape":_add_rect(body,rect),"rect":rect,"low":low,"high":high,"entry":entry}
	height_colliders.append(record);return record

func set_aim_surface(point: Vector2, height_pixels: float) -> void:
	aim_surface_point=point;aim_surface_height=height_pixels

func clear_aim_surface() -> void:aim_surface_point=Vector2.INF

func set_respawn(point: Vector2,height_pixels: float) -> void:
	player_spawn=point;player.spawn_pos=point;respawn_height=height_pixels

func _query_altitude(point: Vector2) -> float:
	var actor=query_entity if is_instance_valid(query_entity) else player
	var altitude: float=actor.height if is_instance_valid(actor) else 0.0
	if actor==player and altitude<-34 and point.distance_squared_to(player.spawn_pos)<.01:
		return 192.0 if point.distance_squared_to(spawn_upper)<.01 else respawn_height
	# Only the picked empty-floor point overrides planning. Never overrides an
	# entity's own foot query, even when floor and gallery share X/Z.
	if aim_surface_point!=Vector2.INF and point.distance_squared_to(aim_surface_point)<.01:
		if not is_instance_valid(actor) or actor.global_position.distance_squared_to(point)>.01:return aim_surface_height
	return altitude

func _surface_enabled(surface: Dictionary) -> bool:
	return surface.get("conditional","")!="bridge_down" or (not bridges.is_empty() and bridges[-1].down)

func _stair_height(point: Vector2) -> float:
	var best:=-INF
	for stair in stairs:
		for i in range(stair.path.size()-1):
			var a: Vector3=stair.path[i];var b: Vector3=stair.path[i+1]
			var start:=Vector2(a.x,a.z);var end:=Vector2(b.x,b.z)
			var segment:=end-start;var length_: float=segment.length()
			if length_<.01:continue
			var direction:=segment/length_;var along: float=(point-start).dot(direction)
			var lateral: float=absf((point-start).cross(direction))
			if along<-.5 or along>length_+.5 or lateral>stair.width/2:continue
			var t_: float=clampf(along/length_,0,1)
			var y: float=lerpf(a.y,b.y,t_)
			if not is_equal_approx(a.y,b.y):
				var count: int=maxi(1,roundi(absf(b.y-a.y)/stair.riser))
				# Exact .15m treads rather than a hidden continuous ramp.
				y=a.y+(b.y-a.y)*ceilf(t_*count)/count
			best=maxf(best,y)
	return best

func _step_tolerance(point: Vector2) -> float:
	if _stair_height(point)>-INF:return 14.0
	if not bridges.is_empty() and bridges[-1].down and bridges[-1].rect.has_point(point):return 4.0 # actual .04m deck lip
	return 2.0

func heightfield(point: Vector2, altitude: float, stair_step:=true) -> float:
	var stair_y:=_stair_height(point)
	var tolerance: float=_step_tolerance(point) if stair_step else 2.0
	var floor_:=-INF
	for surface in surfaces:
		if _surface_enabled(surface) and surface.rect.has_point(point) and surface.height<=altitude+tolerance:
			floor_=maxf(floor_,surface.height)
	if stair_y<=altitude+tolerance:floor_=maxf(floor_,stair_y)
	var cell:=Vector2i((point/T).floor())
	# Existing physical water is ground-level. It cannot block an upper gallery.
	if water_cells.has(cell) and floor_<0.0:
		floor_=0.0 if frozen.has(cell) else _water_bed(point)
	if floor_>-INF:return floor_
	for hole in holes:
		if hole.rect.has_point(point):return hole.bed_height
	return PIT_BOTTOM

func ground_height(point: Vector2) -> float:return heightfield(point,_query_altitude(point))

func _water_bed(point: Vector2) -> float:
	for hole in holes:
		if hole.rect.has_point(point):return hole.bed_height
	return WATER_BED

func terrain_height(point: Vector2) -> float:
	for hole in holes:
		if hole.rect.has_point(point):return hole.bed_height
	return heightfield(point,0,false)

func support_height(point: Vector2, altitude: float) -> float:
	var support:=heightfield(point,altitude)
	for object in objects:
		if not is_instance_valid(object) or not object.alive or object.kind not in ["arca","cubus"] or object.held_by!=null:continue
		if support<0 and not object.has_q("gelidus"):continue
		var top: float=object.height+(18.0 if object.kind=="arca" else 20.0)
		if altitude>=top-5.0 and object.get_rect().grow(1).has_point(point):support=maxf(support,top)
	return support

func below_ledge(_altitude: float) -> bool:return false

func _body_span(entity) -> float:
	return 88.0 if entity.is_wizard else 18.0 if entity.kind=="arca" else 20.0 # existing 1.10m actor capsule

func _collider_enabled(record: Dictionary) -> bool:
	if record.shape.disabled:return false
	if record.entry.get("conditional","")=="bridge_down":return false # support, never a foot wall
	return true

func _overlaps_height(record: Dictionary, altitude: float, span:=20.0) -> bool:
	return altitude+span>record.low+.5 and altitude<record.high-.5

func _record_blocks(record: Dictionary,point: Vector2,altitude: float,span:=20.0) -> bool:
	if not _collider_enabled(record):return false
	if record.entry.get("kind","") in ["support_slab","gallery_support"]:
		if _stair_height(point)>-INF and record.high<=altitude+14:return false
	return _overlaps_height(record,altitude,span)

func _query_wall(point: Vector2, half: Vector2, altitude: float, span:=20.0) -> bool:
	var rect:=Rect2(point-half,half*2)
	for record in height_colliders:
		if record.rect.intersects(rect) and _record_blocks(record,point,altitude,span):return true
	return false

func _rid_entity(rid: RID):
	if rid.is_valid():
		for entity in get_entities():
			if entity.get_rid()==rid:return entity
	return null

func can_cross(point: Vector2, altitude: float) -> bool:
	if not room_rect.has_point(point):return false
	var floor_:=heightfield(point,altitude)
	var tolerance:=_step_tolerance(point)
	if floor_>altitude+tolerance:return false
	# An inaccessible upper floor never catches a lower walker; actual slab sides
	# and architecture determine access. Open ground-level water still blocks.
	if floor_<0 and water_cells.has(Vector2i((point/T).floor())) and altitude<6:return false
	var half:=Vector2(10,10)
	if _query_wall(point,half,altitude,88):return false
	for object in objects:
		if not is_instance_valid(object) or not object.alive or object.kind in ["unda","funis"] or object.held_by!=null:continue
		if absf(object.height-altitude)>22:continue
		if (object.anchored or object.heft()>Lex.IMMOVABLE) and object.get_rect().has_point(point):return false
	return true

func point_blocked(point: Vector2, half: Vector2) -> bool:
	return not room_rect.grow(-minf(half.x,half.y)).has_point(point) or _query_wall(point,half,_query_altitude(point))

func box_clear(point: Vector2, half: Vector2, rid: RID) -> bool:
	var entity=_rid_entity(rid)
	var altitude: float=entity.height if is_instance_valid(entity) else _query_altitude(point)
	if not room_rect.grow(-minf(half.x,half.y)).has_point(point) or _query_wall(point,half,altitude):return false
	var rect:=Rect2(point-half,half*2)
	for object in objects:
		if not is_instance_valid(object) or not object.alive or object.get_rid()==rid or object.kind in ["unda","funis"] or object.held_by!=null:continue
		if absf(object.height-altitude)<20 and object.get_rect().intersects(rect):return false
	return true

func los(a: Vector2,b: Vector2) -> bool:
	var n:=maxi(1,ceili(a.distance_to(b)/8))
	for i in range(1,n):
		if _query_wall(a.lerp(b,float(i)/n),Vector2.ONE,_query_altitude(a)):return false
	return true

func find_path(from: Vector2,to: Vector2,half: Vector2,rid: RID) -> Array:
	var previous=query_entity;var entity=_rid_entity(rid)
	if is_instance_valid(entity):query_entity=entity
	var result: Array=[]
	if _seg_clear(from,to,half,rid):result=[to]
	else:
		var step:=40.0;var graph:=AStarGrid2D.new()
		var low:=Vector2i((room_rect.position/step).floor());var high:=Vector2i((room_rect.end/step).ceil())
		graph.region=Rect2i(low,high-low+Vector2i.ONE);graph.cell_size=Vector2.ONE*step
		graph.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;graph.update()
		var start:=Vector2i((from/step).round());var finish:=Vector2i((to/step).round())
		if graph.region.has_point(start) and graph.region.has_point(finish):
			for y in range(low.y,high.y+1):
				for x in range(low.x,high.x+1):
					var cell:=Vector2i(x,y)
					if cell!=start:graph.set_point_solid(cell,not box_clear(Vector2(cell)*step,half*.9,rid))
			var route:=graph.get_point_path(start,finish)
			for i in range(1,route.size()):result.append(route[i])
			if not result.is_empty() and _seg_clear(result[-1],to,half,rid):result.append(to)
	query_entity=previous;return result

func set_active(value: bool) -> void:
	model_active=value
	for object in objects:
		object.set_physics_process(false)
		if value:object._update_physics()
		else:object.freeze=true;object.set_deferred("freeze",true)
	for wizard in wizards:wizard.set_physics_process(false)
	query_entity=player

func spawn_object(kind: String, material: String, point: Vector2, options: Dictionary={}) -> MagicObject:
	var object: MagicObject=super.spawn_object(kind,material,point,options)
	object.set_physics_process(false)
	if not model_active:object.set_deferred("freeze",true)
	return object

func _sync_height_collisions() -> void:
	var entities:=get_entities().filter(func(e):return e.is_wizard or not e.kind in ["unda","funis"])
	var live: Dictionary={}
	for entity in entities:live[entity.get_instance_id()]=true
	for id in exception_cache.keys():
		if not live.has(id):
			exception_cache.erase(id)
			for row in exception_cache.values():row.erase(id)
	for entity in entities:
		for record in height_colliders:
			var collides:=_record_blocks(record,entity.position,entity.height,_body_span(entity))
			_set_exception(entity,record.body,not collides)
	for i in entities.size():
		for j in range(i+1,entities.size()):
			var a=entities[i];var b=entities[j]
			if absf(a.height-b.height)>maxf(_body_span(a),_body_span(b)):
				_set_exception(a,b,true);_set_exception(b,a,true)
			else:_set_exception(a,b,false);_set_exception(b,a,false)

func _set_exception(entity,body,ignored: bool) -> void:
	var id: int=entity.get_instance_id();var other: int=body.get_instance_id()
	if not exception_cache.has(id):exception_cache[id]={}
	var row: Dictionary=exception_cache[id]
	if row.has(other) and row[other]==ignored:return
	row[other]=ignored
	if ignored:entity.add_collision_exception_with(body)
	else:entity.remove_collision_exception_with(body)

func _ceiling_clamp(entity,old_height: float) -> void:
	if entity.height<=old_height:return
	var span:=_body_span(entity)
	for record in height_colliders:
		if record.entry.get("kind","") not in ["support_slab","gallery_support"] or not record.rect.has_point(entity.position):continue
		if old_height+span<=record.low+.6 and entity.height+span>record.low:
			entity.height=maxf(old_height,record.low-span);entity.vertical_speed=minf(0,entity.vertical_speed)

func _physics_process(delta: float) -> void:
	if not model_active:return
	t+=delta;query_entity=player
	_refresh_terrain();_sync_height_collisions()
	var entities:=get_entities()
	_rule_fire(entities,delta);_rule_magnet(entities);_rule_plates(entities,delta)
	for entity in entities:
		if not is_instance_valid(entity) or not entity.alive:continue
		entity.set_physics_process(false);query_entity=entity
		var previous_height: float=entity.height
		entity._physics_process(delta);_ceiling_clamp(entity,previous_height)
	query_entity=player
	_refresh_terrain();_rule_water();_sync_height_collisions()
	if not encounter_active and is_instance_valid(player) and encounter_rect.has_point(player.position) and player.height<80:encounter_active=true
	_rule_golem(delta)
	query_entity=player

func _on_study_cast(_caster,_text: String,plan: Dictionary) -> void:
	if not plan.get("ok",false):return
	for target in plan.get("targets",[]):
		if is_instance_valid(target) and target.get_meta("event","")=="w7":encounter_active=true
	if plan.get("verb","")=="crea" and encounter_rect.has_point(plan.get("pos",Vector2.INF)):encounter_active=true

func _socket_turning(plate: Dictionary) -> bool:
	var cell: Vector2i=plate.cell
	if not [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN].any(func(step):return flowing.has(cell+step)):return false
	for object in objects:
		if not is_instance_valid(object) or not object.alive:continue
		if object.kind=="rota" and object.held_by==null and not object.has_q("gelidus") and absf(object.height-heightfield(object.position,object.height))<4 and plate.rect.has_point(object.position):return true
	return false

func _rule_plates(entities: Array,delta: float) -> void:
	for plate in plates:plate.pressed=_socket_turning(plate) if plate.get("socket",false) else false
	for gate in gates:
		var inputs:=plates.filter(func(p):return p.get("event","")==gate.event)
		var powered: bool=not inputs.is_empty() and inputs.all(func(p):return p.pressed)
		var occupied: bool=gate.open>.7 and entities.any(func(e):return e.kind!="unda" and e.height<48 and gate.rect.grow(4).intersects(e.get_rect()))
		gate.timer=.6 if powered or occupied else maxf(0,gate.timer-delta)
		gate.open=move_toward(gate.open,1.0 if gate.timer>0 else 0.0,delta*2.5)
		gate.shape.set_deferred("disabled",gate.open>.7)

func golem_powered() -> bool:
	return plates.any(func(p):return p.get("event","")=="w7" and p.get("socket",false) and p.pressed)

func _rule_golem(delta: float) -> void:
	if encounter_active:super._rule_golem(delta)

func _golem_vent(golem) -> void:
	# Explicit architectural adaptation: original w7 16x6.5m equipment volume.
	# All sources inside this volume are affected; event metadata gives no immunity.
	golem_stall=0.0
	for object in objects:
		if not is_instance_valid(object) or not object.alive or object.kind not in ["unda","rota"] or not object.has_q("gelidus"):continue
		if not steam_rect.has_point(object.position):continue
		var covered:=false
		for surface in surfaces:
			if surface.height>golem.height+32 and surface.height<=object.height+4 and surface.rect.has_point(object.position):covered=true;break
		if not covered:object.remove_q("gelidus")
	fx.burst(golem.position,Color(.9,.95,1),30,220,-60)
	fx.text(golem.position+Vector2(0,-64),"蒸汽喷涌，冰全化了",Color(.9,.95,1));Sfx.play("fire")
	steam_released.emit(steam_rect)

func event_done(event: String) -> bool:
	if event=="w7":return _golem()==null
	if event=="return_bridge":return not bridges.is_empty() and bridges[-1].down
	if event=="w3":
		return event_points.has(event) and event_points[event].grow(10).has_point(player.position) and gates.any(func(g):return g.event==event and g.open>.7)
	return false
