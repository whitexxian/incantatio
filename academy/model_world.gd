extends World
## Original physics/semantics in an isolated World2D; no 2D art is presented.
var shared_player: Wizard
var player_spawn := Vector2.ZERO
var model_active := false
var corridor := false
var floor_regions: Array[Rect2] = []
var freeze_before := {}
var room_rect := Rect2(0,0,W,H)
var sample_room := false
var scene_factor := Vector2.ONE
var ramps: Array=[]
var north_lock: CollisionShape2D

func _make_wizard(pos: Vector2, is_player: bool) -> Wizard:
	if is_player:
		player_spawn = pos
		return shared_player
	return super._make_wizard(pos,is_player)

func build_model(data: Dictionary, persistent_player: Wizard) -> void:
	shared_player = persistent_player
	if data.id=="l1":
		_build_sample(data)
		return
	var features: Array=_extract_features(data) if data.get("chapter",false) else []
	super.build(data)
	_build_features(features)
	if data.has("scene_size"):_adapt_geometry(data.scene_size)
	# Legacy decoration scenes were only needed by World.build. Their visual and
	# duplicated tile collisions must not survive inside an HD-2D rule plane.
	for child in obj_layer.get_children():
		if child.name=="Fixtures":child.queue_free()
	for child in get_children():
		if child is Node2D and child!=obj_layer and child!=fx and child!=cam and not child is StaticBody2D:child.queue_free()
	hide()
	set_active(false)

func _adapt_geometry(size_: Vector2) -> void:
	room_rect=Rect2(Vector2.ZERO,size_*80)
	scene_factor=Vector2(size_.x/16.0,size_.y/6.5)
	player_spawn*=scene_factor
	for object in objects:object.position*=scene_factor
	for wizard in wizards:wizard.position*=scene_factor;wizard.spawn_pos*=scene_factor
	for child in get_children():
		if not child is StaticBody2D:continue
		for shape in child.get_children():
			if shape is CollisionShape2D:
				shape.position*=scene_factor
				if shape.shape is RectangleShape2D:
					shape.shape=shape.shape.duplicate();shape.shape.size*=scene_factor
	for key in zones:
		var original: Rect2=zones[key]
		# Group spells retain their original 40px formation spacing and object sizes.
		# Keep the original staging-bay footprint rather than shrinking it with the room.
		zones[key]=Rect2(original.get_center()*scene_factor-original.size/2,original.size)
	for records in [plates,gates,braziers]:
		for record in records:record.rect=Rect2(record.rect.position*scene_factor,record.rect.size*scene_factor)
	if has_door:door=Rect2(door.position*scene_factor,door.size*scene_factor)
	if level.id=="l2" and not "--platform-baseline" in OS.get_cmdline_user_args():
		var left: float=float(level.ledge.column)*40*scene_factor.x
		var front: float=8*40*scene_factor.y
		level.stage_region=Rect2(left,0,room_rect.end.x-left,front)
		for child in get_children():
			if child is StaticBody2D and child.collision_layer==8:
				for shape in child.get_children():shape.queue_free()
				_add_rect(child,Rect2(left,40,2,front-40))
				_add_rect(child,Rect2(left,front,room_rect.end.x-left,2))
		door=Rect2(803,60,44,48)
		var lock_body:=StaticBody2D.new();lock_body.name="NorthExamSeal";lock_body.collision_layer=1;add_child(lock_body)
		north_lock=_add_rect(lock_body,Rect2(750,-3,150,55))
		north_lock.disabled=Game.is_done("l2")


	if level.id=="l11":
		# Retain the original 51px step and two solutions; expose its south face.
		var left: float=float(level.ledge.column)*40*scene_factor.x
		var front: float=9*40*scene_factor.y
		level.stage_region=Rect2(left,0,room_rect.end.x-left,front)
		for child in get_children():
			if child is StaticBody2D and child.collision_layer==8:
				for shape in child.get_children():shape.queue_free()
				_add_rect(child,Rect2(left,40,2,front-40))
				_add_rect(child,Rect2(left,front,room_rect.end.x-left,2))

func _build_sample(data: Dictionary) -> void:
	# Adopt the verified 10x8m sample verbatim. Only scene-space data is adapted;
	# parser, planning, casting, object physics and objective handlers are inherited.
	sample_room=true;room_rect=Rect2(0,0,800,640)
	level=data;mode="lesson";palette=data.palette;grid=data.rows
	obj_layer=Node2D.new();add_child(obj_layer)
	fx=FxLayer.new();add_child(fx)
	cam=Camera2D.new();add_child(cam)
	player=shared_player;player_spawn=Vector2(520,508)
	var solid:=StaticBody2D.new();solid.collision_layer=1;add_child(solid)
	for family in ["architecture","furniture","props"]:
		var entries: Array=JSON.parse_string(FileAccess.get_file_as_string("res://art/"+family+"_colliders.json"))
		for entry in entries:
			var p: Array=entry.center;var size_: Array=entry.size
			var point:=Vector2(float(p[0])+5,4-float(p[1]))*80
			var extent:=Vector2(float(size_[0]),float(size_[1]))*80
			_add_rect(solid,Rect2(point-extent/2,extent))
	zones={"Z":Rect2(336,144,96,64)}
	spawn_object("liber","charta",Vector2(556,448))
	practice_origin=Marker2D.new();obj_layer.add_child(practice_origin);practice_origin.position=Vector2(210,432)
	practice_stone=spawn_object("sphaera","lapis",practice_origin.position)
	mounted_stone=spawn_object("sphaera","lapis",Vector2(230,320),{"anchored":true})
	hide();set_active(false)

func build_corridor(persistent_player: Wizard, regions: Array[Rect2]) -> void:
	corridor = true
	shared_player = persistent_player
	floor_regions = regions
	level = {"id":"academy_hall","mode":"lab","palette":Levels.PAL[0]}
	mode = "lab"
	palette = Levels.PAL[0]
	for y in ROWS: grid.append(".".repeat(COLS))
	obj_layer = Node2D.new()
	add_child(obj_layer)
	fx = FxLayer.new()
	add_child(fx)
	cam = Camera2D.new()
	add_child(cam)
	player = persistent_player
	obj_layer.add_child(player)
	player.position = Vector2(0,15*80)
	player.setup(self,true)
	wizards.append(player)
	hide()
	model_active = true

# ------------------------------------------------------------------ chapter terrain
## Water, wheels, drawbridges and the waterworks golem. Marks in a chapter room's rows:
##   a water   A water source   i water, frozen at the start
##   O wheel socket   V socket with an iron wheel   v loose iron wheel, frozen
##   = drawbridge over a pit   t the rope holding it up   B the golem
const WATER_BED := -30.0
const GOLEM_BLOW := 4000.0
var water_cells := {}
var water_sources: Array[Vector2i] = []
var frozen := {}
var flowing := {}
var bridges: Array = []
var golem_timer := 4.0
var golem_windup := 0.0
var golem_stall := 0.0

func _extract_features(data: Dictionary) -> Array:
	var features: Array=[]
	var rows: Array[String]=[]
	for y in ROWS:
		var row: String=data.rows[y]
		var out:=""
		for x in COLS:
			var mark: String=row[x]
			if mark in ["a","A","i","O","V","v","=","t","B"]:
				features.append([mark,Vector2i(x,y)])
				out+="~" if mark=="=" else "."
			else:out+=mark
		rows.append(out)
	data.rows=rows
	return features

func _build_features(features: Array) -> void:
	var span:=Rect2()
	var tether:=Vector2.INF
	for feature in features:
		var cell: Vector2i=feature[1]
		var point:=(Vector2(cell)+Vector2(.5,.5))*T
		match feature[0]:
			"a","A","i":
				water_cells[cell]=true
				if feature[0]=="A":water_sources.append(cell)
				spawn_object("unda","aqua",point,{"anchored":true,"quals":["gelidus"] if feature[0]=="i" else []})
			"O","V":
				# A socket is a plate that no weight can press; only a turning wheel does.
				plates.append({"rect":Rect2(Vector2(cell)*T,Vector2(T,T)).grow(8),"weight":0.0,"pressed":false,"need":1.0e9,"socket":true,"cell":cell})
				if feature[0]=="V":spawn_object("rota","ferrum",point,{"anchored":level.get("boss",false)})
			"v":spawn_object("rota","ferrum",point,{"quals":["gelidus"]})
			"=":
				var rect:=Rect2(Vector2(cell)*T,Vector2(T,T))
				span=rect if span.size==Vector2.ZERO else span.merge(rect)
			"t":
				tether=point
				spawn_object("funis","lignum",point,{"anchored":true,"height":82.0})
			"B":spawn_object("machina","ferrum",point,{"anchored":true,"hp":3.0})
	if span.size!=Vector2.ZERO:bridges.append({"rect":span,"tether":tether,"down":false})
	_refresh_terrain()

func _refresh_terrain() -> void:
	if water_cells.is_empty() and bridges.is_empty():return
	frozen.clear()
	var driven: Array[Vector2i]=[]
	var ropes: Array=[]
	for object in objects:
		if not is_instance_valid(object) or not object.alive:continue
		if object.kind=="funis":ropes.append(object.global_position)
		if object.kind!="unda":continue
		var cell:=Vector2i((object.global_position/T).floor())
		if object.has_q("gelidus"):frozen[cell]=true
		elif object.has_q("fluens"):driven.append(cell)
	for bridge in bridges:
		bridge.down=not ropes.any(func(point):return point.distance_to(bridge.tether)<12.0)
	# Water runs from every inlet, and from any water told to flow, until ice stops it.
	flowing.clear()
	var queue: Array[Vector2i]=driven
	for cell in water_sources:
		if not frozen.has(cell):queue.append(cell)
	while not queue.is_empty():
		var cell: Vector2i=queue.pop_back()
		if flowing.has(cell):continue
		flowing[cell]=true
		for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i=cell+step
			if water_cells.has(next) and not frozen.has(next) and not flowing.has(next):queue.append(next)

## Ground as built: water is always its bed and a bridge always its pit.
func terrain_height(pt: Vector2) -> float:
	if water_cells.has(Vector2i((pt/T).floor())):return WATER_BED
	for bridge in bridges:
		if bridge.rect.has_point(pt):return PIT_BOTTOM
	return ground_height(pt)

func _socket_turning(plate: Dictionary) -> bool:
	var cell: Vector2i=plate.cell
	if not [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN].any(func(step):return flowing.has(cell+step)):return false
	for object in objects:
		if object.alive and object.kind=="rota" and object.held_by==null and not object.has_q("gelidus") and absf(object.height-ground_height(object.global_position))<4.0 and plate.rect.has_point(object.global_position):return true
	return false

func _rule_plates(ents: Array, delta: float) -> void:
	if not plates.any(func(plate):return plate.get("socket",false)):
		super._rule_plates(ents,delta);return
	var all_pressed:=true
	for plate in plates:
		var pressed:=false
		if plate.get("socket",false):pressed=_socket_turning(plate)
		else:
			var weight:=0.0
			for e in ents:
				if e.kind!="funis" and e.kind!="unda" and absf(e.height-ground_height(e.global_position))<4.0 and plate.rect.has_point(e.global_position):weight+=e.heft()
			plate.weight=weight
			pressed=weight>=plate.need
		if pressed!=plate.pressed:Sfx.play("plate")
		plate.pressed=pressed
		all_pressed=all_pressed and pressed
	for g in gates:
		var area: Rect2=g.rect
		var occupied: bool=g.open>0.7 and ents.any(func(e):return e.kind!="unda" and area.grow(4).intersects(e.get_rect()))
		g.timer=0.6 if all_pressed or occupied else maxf(0.0,g.timer-delta)
		var before: float=g.open
		g.open=move_toward(before,1.0 if g.timer>0.0 else 0.0,delta*2.5)
		var opened: bool=g.open>0.7
		if g.shape.disabled!=opened:g.shape.set_deferred("disabled",opened)
		if before==0.0 and g.open>0.0:Sfx.play("gate")

func _rule_water() -> void:
	for e in get_entities():
		if e.is_wizard or e.kind=="unda" or not e.has_q("ardens"):continue
		if e.height<-10.0 and water_cells.has(Vector2i((e.global_position/T).floor())):
			e.remove_q("ardens")
			fx.text(e.global_position+Vector2(0,-24),"被水浇灭",Color(0.7,0.9,1))
	if is_instance_valid(player) and player.world==self and player.height<-20.0 and water_cells.has(Vector2i((player.global_position/T).floor())):
		fx.text(player.global_position+Vector2(0,-40),"被水冲回岸边",Color(0.7,0.9,1))
		player._respawn()

func _golem():
	for object in objects:
		if object.alive and object.kind=="machina":return object
	return null

func golem_powered() -> bool:
	return plates.any(func(plate):return plate.get("socket",false) and plate.pressed)

func _rule_golem(delta: float) -> void:
	var golem=_golem()
	if golem==null or not is_instance_valid(player) or player.world!=self or not player.alive:return
	if not golem_powered():
		golem_timer=2.4;golem_windup=0.0;golem_stall+=delta
		# On its last plate the golem vents by itself: the opening is short.
		if golem.hp_threshold<=1.0 and golem_stall>5.0:_golem_vent(golem)
		return
	golem_stall=0.0
	if golem_windup>0.0:
		golem_windup-=delta
		if golem_windup<=0.0:
			_golem_throw(golem)
			golem_timer=[1.7,2.1,2.6][clampi(int(golem.hp_threshold)-1,0,2)]
		return
	golem_timer-=delta
	if golem_timer<=0.0:
		golem_windup=0.9
		golem.flash=1.0
		fx.text(golem.global_position+Vector2(0,-64),"咔哒……",Color(1,0.8,0.5))
		Sfx.play("plate")

func _golem_throw(golem) -> void:
	var direction: Vector2=(player.global_position-golem.global_position).normalized()
	var point: Vector2=golem.global_position+direction*62.0
	if not box_clear(point,Vector2(14,14),golem.get_rid()):return
	var shots: Array=objects.filter(func(o):return o.alive and o.has_meta("golem_shot"))
	if shots.size()>=4:destroy_object(shots[0],"dissolve")
	var ball:=spawn_object("sphaera","lapis",point,{})
	ball.set_meta("golem_shot",true)
	# Its stones are brittle: they crumble a moment after they land.
	ball.life=2.6
	ball.launch(direction*700.0,clampf(point.distance_to(player.global_position)/700.0,0.2,1.4))
	Sfx.play("iace")

func _golem_vent(golem) -> void:
	golem_stall=0.0
	for object in objects:
		if object.alive and object.kind in ["unda","rota"] and object.has_q("gelidus"):object.remove_q("gelidus")
	fx.burst(golem.global_position,Color(0.9,0.95,1),30,220.0,-60.0)
	fx.text(golem.global_position+Vector2(0,-64),"蒸汽喷涌，冰全化了",Color(0.9,0.95,1))
	Sfx.play("fire")

func on_impact(o: MagicObject, body: Node, pv: Vector2) -> void:
	if not (body is MagicObject and body.kind=="machina" and body.alive):
		super.on_impact(o,body,pv);return
	if o.has_meta("golem_shot") and o.cast_age>90.0:return
	var blow: float=o.heft()*pv.length()
	if golem_powered():
		# A running shell throws the missile off to one side, clear of the line of fire.
		fx.text(body.global_position+Vector2(0,-48),"外壳运转中，弹开了",Color(1,0.8,0.6));Sfx.play("thud")
		o.launch((-pv.normalized()).rotated(1.1 if o.global_position.y<=body.global_position.y else -1.1)*420.0,0.35);return
	if blow<GOLEM_BLOW:
		fx.text(body.global_position+Vector2(0,-48),"力道不足 %d/%d"%[int(blow),int(GOLEM_BLOW)],Color(1,0.8,0.6));Sfx.play("thud");return
	body.hp_threshold-=1.0
	body.flash=1.0
	destroy_object(o,"break")
	shake(8.0)
	fx.burst(body.global_position,Color(1,0.75,0.4),26,240.0,500.0,3.5)
	Sfx.play("impact")
	if body.hp_threshold<=0.0:destroy_object(body,"break")
	else:_golem_vent(body)

func set_active(value: bool) -> void:
	model_active = value
	_refresh_terrain()
	for object in objects:
		if value:
			object._update_physics()
		else:
			freeze_before[object.get_instance_id()] = object.freeze
			object.freeze = true
			object.set_deferred("freeze",true)
	for object in objects: object.set_physics_process(value)
	for wizard in wizards: wizard.set_physics_process(value)

func _process(_delta: float) -> void:
	pass

func _physics_process(delta: float) -> void:
	if model_active:
		_refresh_terrain()
		super._physics_process(delta)
		if not water_cells.is_empty():_rule_water()
		if level.get("boss",false):_rule_golem(delta)

func ground_height(pt: Vector2) -> float:
	if corridor:
		for ramp in ramps:
			if ramp.rect.has_point(pt):return float(ramp.height)*(pt.y-ramp.rect.position.y)/ramp.rect.size.y
		return 0
	if level.has("stage_region"):
		return float(level.ledge.height) if level.stage_region.has_point(pt) else 0.0
	var cell:=Vector2i((pt/T).floor())
	if water_cells.has(cell):return 0.0 if frozen.has(cell) else WATER_BED
	for bridge in bridges:
		if bridge.down and bridge.rect.has_point(pt):return 0.0
	return 0.0 if corridor else super.ground_height(pt/scene_factor)

func can_cross(pt: Vector2, altitude: float) -> bool:
	if not corridor and not water_cells.is_empty():
		# Nobody wades: open water turns a walker back at the bank. Ice carries them.
		if ground_height(pt)>altitude+2.0:return false
		var cell:=Vector2i((pt/T).floor())
		if water_cells.has(cell) and not frozen.has(cell) and altitude<6.0:return false
		for object in objects:
			if object.kind in ["unda","funis"] or object.held_by!=null:continue
			if (object.anchored or object.heft()>Lex.IMMOVABLE) and object.get_rect().has_point(pt):return false
		return true
	if not corridor: return super.can_cross(pt,altitude)
	return ground_height(pt)<=altitude+2 and floor_regions.any(func(rect):return rect.has_point(pt))

func point_blocked(pt: Vector2, half: Vector2) -> bool:
	if not corridor and not sample_room and scene_factor==Vector2.ONE:return super.point_blocked(pt,half)
	if not _inside_custom_floor(pt,half):return true
	return _custom_query(pt,half,1,RID())

func box_clear(pt: Vector2, half: Vector2, rid: RID) -> bool:
	if not corridor and not sample_room and scene_factor==Vector2.ONE:return super.box_clear(pt,half,rid)
	return _inside_custom_floor(pt,half) and not _custom_query(pt,half,3,rid)

func _inside_custom_floor(pt: Vector2, half: Vector2) -> bool:
	if not corridor:return room_rect.grow(-minf(half.x,half.y)).has_point(pt)
	return floor_regions.any(func(rect):return rect.grow(-minf(half.x,half.y)).has_point(pt))

func _custom_query(pt: Vector2, half: Vector2, mask: int, rid: RID) -> bool:
	var query:=PhysicsShapeQueryParameters2D.new();var shape:=RectangleShape2D.new();shape.size=half*2
	query.shape=shape;query.transform=Transform2D(0,pt);query.collision_mask=mask
	if rid.is_valid():query.exclude=[rid]
	return not get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()

func find_path(from: Vector2, to: Vector2, half: Vector2, rid: RID) -> Array:
	if not corridor:return super.find_path(from,to,half,rid)
	# Hallways are orthogonal and open; routes bend along the central spine.
	if _seg_clear(from,to,half,rid):return [to]
	var mid := Vector2(0,from.y)
	var next := Vector2(0,to.y)
	return [mid,next,to]
