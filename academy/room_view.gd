extends Node3D
## Authored GLB modules represent the unchanged canonical rule geometry.
const Actor = preload("res://academy/pixel_actor.gd")
const FloorInstances = preload("res://academy/multimesh_floor.gd")
const Elemental = preload("res://academy/elemental_room_decor.gd")
const Advanced = preload("res://academy/advanced_room_decor.gd")
const Duel = preload("res://academy/duel_room_decor.gd")
const Alchemy = preload("res://academy/alchemy_room_decor.gd")
const Waterworks = preload("res://academy/waterworks_view.gd")
var desc: Dictionary
var model: World
var bank: RefCounted
var entity_views := {}
var entity_stamps := {}
var gates := []
var braziers := []
var plates := []
var wall_meshes := []
var enemy_view
var floor_count := 0
var furniture_footprints: Array = []
var connection_left: Node3D
var connection_right: Node3D

func configure(description: Dictionary, world: World, assets: RefCounted) -> void:
	desc=description;model=world;bank=assets;position=desc.origin
	var width: float=desc.get("width",16.0)
	var depth: float=desc.get("depth",6.5)
	var authored_size: bool=depth==8
	var shell: Node3D=Waterworks.architecture("PumpRoomShell") if desc.has("chapter") else bank.instance("modules","RoomShell" if authored_size else "RoomShell16x65")
	add_child(shell);shell.position=Vector3.ZERO if desc.has("chapter") else Vector3(width/2,0,depth/2)
	if authored_size:shell.scale=Vector3(width/10,1,depth/8)
	for child in shell.find_children("*","MeshInstance3D",true,false):
		if str(child.name).contains("_Floor_"):child.hide()
		elif authored_size and str(child.name).contains("Foreground"):child.hide()
		elif desc.id=="l2" and str(child.name).contains("NorthWall") and ResourceLoader.exists("res://assets/models/north_exam_wall.glb"):child.hide()
		elif child is MeshInstance3D:
			if desc.id=="l1" and str(child.name).contains("NorthWall"):child.position.z+=1.25
			wall_meshes.append(child)
	if desc.id=="l2" and ResourceLoader.exists("res://assets/models/north_exam_wall.glb"):
		var north: Node3D=load("res://assets/models/north_exam_wall.glb").instantiate();add_child(north)
		connection_left=north.find_child("DoorLeafL",true,false);connection_right=north.find_child("DoorLeafR",true,false)
		for mesh in north.find_children("*","MeshInstance3D",true,false):wall_meshes.append(mesh)
	_build_floor()
	var door_x: float=(desc.entry_column+.5)*.5
	_build_south_section(0,door_x-.75)
	_build_south_section(door_x+.75,width)
	_build_internal_walls()
	# Place real furnishings in safe wall niches, not on puzzle/throw routes.
	if desc.id in ["l1","l2","l3","lab"]:
		_place_furniture("Library_West_North",Vector3(.85,0,2.5),0)
		_place_furniture("Library_West_South",Vector3(width-.85,0,2.5),PI)
	if desc.id=="l3":
		_place_furniture("Library_West_North",Vector3(.85,0,4.6),0)
		_place_furniture("Library_West_South",Vector3(width-.85,0,4.6),PI)
		for x in [2.2,width-2.2]:
			_place_furniture("Desk_Study_A",Vector3(x,0,depth-1.6),0)
			_place_furniture("Desk_Study_A_chair",Vector3(x,0,depth-.8),0)
		_decor("Planter",Vector3(1.5,0,1.5))
	if desc.id=="l2":
		_place_furniture("Desk_Study_A",Vector3(2.7,0,2.8),0)
		_place_furniture("Desk_Study_A_chair",Vector3(2.7,0,3.6),0)
		_place_furniture("Desk_Study_B",Vector3(9.1,0,2.0),0)
		_place_furniture("Desk_Study_B_chair",Vector3(9.1,0,2.8),0)
		_decor("ReadingLamp",Vector3(8.8,.5375,.95))
		_decor("Planter",Vector3(1.25,0,1.0))
	if desc.id in ["l2","l3"]:_authored_lighting(width,depth)
	if desc.id in ["l4","l5","l6"]:Alchemy.decorate(self)
	elif desc.id=="lab":
		_place_furniture("Alchemy_Workbench",Vector3(width-2.6,0,1.0),0)
	elif not desc.has("chapter") and not desc.id in ["l7","l8","l9","l10","l11","l12","d1","d2","d3"]:
		_place_furniture("Teacher_Lectern",Vector3(2.4,0,1.0),0)
	for key in model.zones:
		var rect: Rect2=model.zones[key]
		var tray: Node3D=bank.instance("props","ReturnTray");add_child(tray)
		tray.position=_point(rect.get_center(),model.ground_height(rect.get_center()))
		tray.scale=Vector3(maxf(.8,rect.size.x/80/1.2),1,maxf(.65,rect.size.y/80/.8))
		var signal_: Node3D=bank.instance("props","Crystal");add_child(signal_);signal_.position=tray.position+Vector3(0,.5,0);signal_.scale=Vector3.ONE*.18;signal_.set_meta("goal_beacon",true)
	if model.has_door:
		var goal: Node3D=bank.instance("props","Crystal");add_child(goal)
		goal.position=_point(model.door.get_center(),model.ground_height(model.door.get_center()))+Vector3(0,.15,0)
		goal.scale=Vector3.ONE*.5
		if desc.id!="l2":
			# The completion stand is its own object, never a second mentor lectern:
			# an open hoop holding the crystal until the lesson is recorded, then a seal.
			var stand_pos: Vector3=_point(model.door.get_center())+Vector3(.8,0,0)
			var station: Node3D=_focus("RecordStation")
			remove_child(goal);station.add_child(goal)
			goal.position=Vector3(0,1.27,-.17);goal.scale=Vector3.ONE*.3;goal.set_meta("goal_beacon",true)
			var waiting:=OmniLight3D.new();station.add_child(waiting);waiting.position=Vector3(0,1.3,-.5)
			waiting.light_color=Color(.35,.9,.85);waiting.light_energy=1.1;waiting.omni_range=2.4;waiting.shadow_enabled=false;waiting.set_meta("goal_beacon",true)
			var seal: Node3D=_focus("RecordSeal");station.add_child(seal);seal.set_meta("goal_recorded",true);seal.hide()
			var recorded:=OmniLight3D.new();station.add_child(recorded);recorded.position=Vector3(0,1.3,-.5)
			recorded.light_color=Color(1,.78,.38);recorded.light_energy=.9;recorded.omni_range=2.2;recorded.shadow_enabled=false;recorded.set_meta("goal_recorded",true);recorded.hide()
			_place_furniture("Teacher_Lectern",stand_pos,-PI/2,station)
	var lamp:=OmniLight3D.new();add_child(lamp);lamp.position=Vector3(8,3,3)
	lamp.light_color=Color(.60,.74,.82) if desc.has("chapter") else Color(1,.72,.44);lamp.light_energy=.85 if desc.has("chapter") else 2.0;lamp.omni_range=10
	_build_live_mechanisms()
	if desc.id in ["l7","l8","l9"]:Elemental.decorate(self)
	elif desc.id in ["l10","l11","l12"]:Advanced.decorate(self)
	elif desc.id in ["d1","d2","d3"]:Duel.decorate(self)
	elif desc.has("chapter"):Waterworks.decorate(self)

func _build_live_mechanisms() -> void:
	for gate in model.gates:
		var visual: Node3D=bank.instance("props","Gate");add_child(visual)
		visual.position=_point(gate.rect.get_center());visual.rotation.y=PI/2
		visual.scale.x=maxf(.5,gate.rect.size.y/80/1.5)
		gates.append(visual)
		var frame: Node3D=bank.instance("modules","DoorFrame");add_child(frame)
		frame.position=_point(gate.rect.get_center());frame.rotation.y=PI/2;frame.scale.x=maxf(.5,gate.rect.size.y/80/1.8)
		frame.set_meta("live_mechanism",true)
	for bowl in model.braziers:
		var visual: Node3D=bank.instance("props","Brazier");add_child(visual);visual.position=_point(bowl.rect.get_center())
		var light:=OmniLight3D.new();visual.add_child(light);light.position.y=.75
		light.light_color=Color(1,.35,.10);light.light_energy=2;light.omni_range=2;light.shadow_enabled=false
		braziers.append(visual)
	for plate in model.plates:
		var visual: Node3D=Waterworks.socket(self,plate) if plate.get("socket",false) else bank.instance("props","Plate")
		add_child(visual);visual.position=_point(plate.rect.get_center())
		if not plate.get("socket",false):visual.scale=Vector3(maxf(.7,plate.rect.size.x/80),1,maxf(.7,plate.rect.size.y/80))
		plates.append(visual)
	if model.enemy:
		enemy_view=Actor.new();add_child(enemy_view);enemy_view.setup(load("res://assets/characters/hd/mentor_48.png"),2,false)
		enemy_view.set_physics_process(false);enemy_view.collision_layer=0;enemy_view.collision_mask=0
		enemy_view.sprite.position.y=enemy_view.foot_offset_m/cos(deg_to_rad(55))
		_pick_area(enemy_view,model.enemy,Vector3(.55,1.4,.55))
	Waterworks.mechanisms(self)
	sync()

func _point(p: Vector2, height:=0.0) -> Vector3:return Vector3(p.x/80,height/80,p.y/80)

func _build_floor() -> void:
	var template: Node3D=bank.instance("modules","FloorTileHalf")
	var groups:={"ground":[],"raised":[],"pit":[]}
	# Merge contiguous canonical height cells before laying world-scale stone slabs.
	# Heights/pits remain exact; the old rule grid no longer dictates paving density.
	var used:={}
	for row in World.ROWS:
		for col in World.COLS:
			if used.has(Vector2i(col,row)):continue
			var height: float=model.terrain_height(Vector2(col*40+20,row*40+20)*model.scene_factor)
			var cols:=1
			while col+cols<World.COLS and not used.has(Vector2i(col+cols,row)) and is_equal_approx(height,model.terrain_height(Vector2((col+cols)*40+20,row*40+20)*model.scene_factor)):cols+=1
			var rows:=1
			while row+rows<World.ROWS:
				var same:=true
				for dx in cols:
					if used.has(Vector2i(col+dx,row+rows)) or not is_equal_approx(height,model.terrain_height(Vector2((col+dx)*40+20,(row+rows)*40+20)*model.scene_factor)):same=false;break
				if not same:break
				rows+=1
			for dy in rows:
				for dx in cols:used[Vector2i(col+dx,row+dy)]=true
			var rect:=Rect2(Vector2(col*.5,row*.5)*model.scene_factor,Vector2(cols*.5,rows*.5)*model.scene_factor)
			var z: float=rect.position.y
			var course:=0
			while z<rect.end.y-.001:
				var slab_depth: float=minf(.72,rect.end.y-z)
				var x: float=rect.position.x
				while x<rect.end.x-.001:
					var slab_width: float=minf(.48 if course%2 and is_equal_approx(x,rect.position.x) else .96,rect.end.x-x)
					var basis:=Basis.IDENTITY.scaled(Vector3(slab_width/.5,1,slab_depth/.5))
					groups["pit" if height<0 else "raised" if height>0 else "ground"].append(Transform3D(basis,Vector3(x+slab_width/2,height/80,z+slab_depth/2)))
					x+=slab_width
				z+=slab_depth;course+=1

	var stone_light: Material
	var palette_source: Node3D=bank.instance("modules","RoomShell")
	for mesh in palette_source.find_children("*","MeshInstance3D",true,false):
		if mesh is MeshInstance3D and str(mesh.name).contains("_stone_light"):
			stone_light=mesh.mesh.surface_get_material(0);break
	palette_source.free()
	for child in template.find_children("*","MeshInstance3D",true,false):
		if not child is MeshInstance3D:continue
		for key in groups:
			var transforms: Array=groups[key]
			if transforms.is_empty():continue
			var multi:=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.mesh=child.mesh
			var instance:=FloorInstances.new();instance.multimesh=multi
			for transform_ in transforms:instance.authored_transforms.append(transform_*child.transform)
			if key=="raised" and str(child.name).ends_with("_stone") and stone_light!=null and not "--platform-baseline" in OS.get_cmdline_user_args() and not "--platform-shape" in OS.get_cmdline_user_args():instance.material_override=stone_light
			add_child(instance)
	floor_count=groups.ground.size()+groups.raised.size();template.free()
	if desc.id=="l2" and ResourceLoader.exists("res://assets/models/north_exam_stage.glb") and not "--platform-baseline" in OS.get_cmdline_user_args():
		var stage: Node3D=load("res://assets/models/north_exam_stage.glb").instantiate();add_child(stage)
		return
	for y in range(1,World.ROWS-1):
		for x in range(1,World.COLS-1):
			if model.grid[y][x]!="~":continue
			for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if model.grid[y+offset.y][x+offset.x]=="~":continue
				var edge: Node3D=bank.instance("modules","PitEdgeHalf");add_child(edge)
				edge.position=Vector3(((x+.5)*.5+offset.x*.25)*model.scene_factor.x,0,((y+.5)*.5+offset.y*.25)*model.scene_factor.y)
				edge.rotation.y=atan2(-offset.x,-offset.y)
	if model.level.has("ledge"):
		var boundary: float=float(model.level.ledge.column)*.5*model.scene_factor.x
		var height: float=float(model.level.ledge.height)/80
		var depth: float=model.level.stage_region.end.y/80 if model.level.has("stage_region") else float(desc.get("depth",6.5))
		for i in int(ceil(depth*2)):
			var length_: float=minf(.5,depth-i*.5)
			var edge: Node3D=bank.instance("modules","PitEdgeHalf");add_child(edge)
			edge.position=Vector3(boundary,height,i*.5+length_/2);edge.rotation.y=-PI/2;edge.scale.x=length_/.5
		if model.level.has("stage_region"):
			var width: float=float(desc.width)-boundary
			for i in int(ceil(width*2)):
				var length_: float=minf(.5,width-i*.5)
				var edge: Node3D=bank.instance("modules","PitEdgeHalf");add_child(edge)
				edge.position=Vector3(boundary+i*.5+length_/2,height,depth);edge.scale.x=length_/.5

func _build_south_section(start: float, end: float) -> void:
	if end-start<.1:return
	var segment: Node3D=Waterworks.wall("SouthWall4") if desc.has("chapter") else bank.instance("modules","SouthWall4");add_child(segment)
	segment.position=Vector3((start+end)/2,0,desc.get("depth",6.5));segment.scale.x=(end-start)/4
	# The cutaway cap stays visible, but its upper face never blocks the actor.
	for mesh in segment.find_children("*","MeshInstance3D",true,false):
		wall_meshes.append(mesh)

func _build_internal_walls() -> void:
	var used:={}
	for y in range(1,World.ROWS-1):
		for x in range(1,World.COLS-1):
			if used.has(Vector2i(x,y)) or model.grid[y][x]!="#":continue
			if model.grid[y].count("#")>=World.COLS-2:continue
			if desc.id=="l1" and x in [1,30]:continue
			var horizontal:=1
			while x+horizontal<World.COLS-1 and model.grid[y][x+horizontal]=="#":horizontal+=1
			var vertical:=1
			while y+vertical<World.ROWS-1 and model.grid[y+vertical][x]=="#":vertical+=1
			var length:=maxi(horizontal,vertical)
			var low_cut: bool=false
			if vertical>horizontal:
				for object in model.objects:
					if absf(object.global_position.x-(x+.5)*40*model.scene_factor.x)<32 and object.global_position.y<y*40*model.scene_factor.y:low_cut=true
			var segment: Node3D=Waterworks.wall("SouthWall2" if low_cut else "FullWall2") if desc.has("chapter") else bank.instance("modules","SouthWall2" if low_cut else "FullWall2");add_child(segment)
			if vertical>horizontal:
				segment.position=Vector3((x+.5)*.5,0,(y+vertical*.5)*.5);segment.rotation.y=PI/2
				for j in vertical:used[Vector2i(x,y+j)]=true
			else:
				segment.position=Vector3((x+horizontal*.5)*.5,0,(y+.5)*.5)
				for j in horizontal:used[Vector2i(x+j,y)]=true
			segment.position.x*=model.scene_factor.x;segment.position.z*=model.scene_factor.y
			segment.scale=Vector3(length*.25*(model.scene_factor.y if vertical>horizontal else model.scene_factor.x),.5 if low_cut else .75,1)
			for mesh in segment.find_children("*","MeshInstance3D",true,false):
				wall_meshes.append(mesh)
				# Interior partitions step back in value so the things between them lead.
				for surface in mesh.mesh.get_surface_count():mesh.set_surface_override_material(surface,_receded(mesh.mesh.surface_get_material(surface)))
	# Close the unused exterior side portal with a matching authored wall module.
	# The east portal remains a windowed examination alcove in reach-objective rooms.
	for x in ([] if desc.has("chapter") else [0.0,float(desc.get("width",16.0))]):
		var closure: Node3D=bank.instance("modules","FullWall2");add_child(closure)
		closure.position=Vector3(x,0,desc.get("depth",6.5)/2);closure.rotation.y=PI/2
		for mesh in closure.find_children("*","MeshInstance3D",true,false):wall_meshes.append(mesh)

func _place_furniture(name_: String, point: Vector3, angle: float, custom: Node3D=null) -> void:
	point.y=model.ground_height(Vector2(point.x,point.z)*80)/80
	var visual: Node3D=custom if custom!=null else bank.instance("furniture",name_)
	# A custom piece keeps the given footprint but faces the camera side itself.
	add_child(visual);visual.position=point;visual.rotation.y=angle if custom==null else 0.0
	# Decorative furniture stays within the existing north non-walkable boundary.
	# Add narrow physical feet only when the original model has clear ground there.
	var size_: Vector2={"Library_West_North":Vector2(.66,1.91),"Library_West_South":Vector2(.66,1.91),"Teacher_Lectern":Vector2(.91,.67),"Alchemy_Workbench":Vector2(2.66,.92),"Desk_Study_A_chair":Vector2(.52,.53),"Desk_Study_B_chair":Vector2(.52,.53)}.get(name_,Vector2(1.5,.8))
	size_=Vector2(absf(cos(angle))*size_.x+absf(sin(angle))*size_.y,absf(sin(angle))*size_.x+absf(cos(angle))*size_.y)*80
	var footprint:=Rect2(Vector2(point.x,point.z)*80-size_/2,size_)
	var safe:=true
	for object in model.objects:
		if footprint.grow(24).has_point(object.global_position):safe=false
	for zone in model.zones.values():
		if footprint.grow(40).intersects(zone):safe=false
	if not safe:
		if custom==null:visual.queue_free()
		return
	var body:=StaticBody2D.new();model.obj_layer.add_child(body);body.collision_layer=1
	var shape:=CollisionShape2D.new();var rectangle:=RectangleShape2D.new();rectangle.size=footprint.size;shape.shape=rectangle;shape.position=footprint.get_center();body.add_child(shape)
	furniture_footprints.append(footprint)

func _decor(module: String, point: Vector3) -> Node3D:
	var item: Node3D=bank.instance("decor",module);add_child(item);item.position=point
	if module in ["ReadingLamp","Planter"] and absf(point.y-model.ground_height(Vector2(point.x,point.z)*80)/80)<.05:
		var width: float=.42 if module=="ReadingLamp" else .5
		var footprint:=Rect2(Vector2(point.x-width/2,point.z-width/2)*80,Vector2.ONE*width*80)
		var body:=StaticBody2D.new();body.collision_layer=1;model.obj_layer.add_child(body);model._add_rect(body,footprint);furniture_footprints.append(footprint)
	return item

func _authored_lighting(width: float, depth: float) -> void:
	_decor("Chandelier",Vector3(width*.5,3,2.4))
	for x in [width*.35,width*.65]:
		_decor("WallSconce",Vector3(x,1.75,.4))
		var light:=OmniLight3D.new();add_child(light);light.position=Vector3(x,2.35,.9);light.light_color=Color(1,.72,.44);light.light_energy=1.5;light.omni_range=4.5
	for x in [width*.24,width*.5,width*.76]:
		var light:=SpotLight3D.new();add_child(light);light.position=Vector3(x,2.65,.3)
		light.look_at_from_position(light.position,Vector3(x-.7,0,4.5));light.light_color=Color(.62,.6,.94);light.light_energy=1.8;light.spot_range=7;light.spot_angle=35;light.shadow_enabled=true

func sync() -> void:
	if connection_left:
		connection_left.rotation.y=lerp_angle(connection_left.rotation.y,deg_to_rad(110) if Game.is_done("l2") else 0.0,minf(1,get_process_delta_time()*12))
	if connection_right:
		connection_right.rotation.y=lerp_angle(connection_right.rotation.y,deg_to_rad(-110) if Game.is_done("l2") else 0.0,minf(1,get_process_delta_time()*12))
	var live:={}
	for object in model.objects:
		if not is_instance_valid(object) or not object.alive:continue
		var id: int=object.get_instance_id();live[id]=true
		var stamp: String=object.kind+"/"+object.substance
		if entity_stamps.get(id,"")!=stamp:
			if entity_views.has(id):entity_views[id].queue_free()
			var root:=Node3D.new();add_child(root)
			var module: String={"liber":"Book","arca":"Crate","cubus":"StoneCube","sphaera":"IronSphere","obex":"Barrier","simulacrum":"TargetDummy","funis":"Rope","lucerna":"Brazier"}.get(object.kind,"StoneCube")
			if object.kind in ["cubus","arca"] and object.substance=="glacies":module="IceCube"
			elif object.kind in ["cubus","arca"] and object.substance=="lapis":module="StoneCube"
			elif object.kind=="sphaera":module={"lignum":"WoodSphere","lapis":"StoneSphere"}.get(object.substance,"IronSphere")
			elif object.kind=="simulacrum" and object.substance=="ferrum":module="IronDummy"
			var family: String="props"
			if object.kind=="arca" and object.substance in ["lignum","ferrum"] and ResourceLoader.exists("res://assets/models/coffer_assets.glb"):
				family="coffers";module="WoodCoffer" if object.substance=="lignum" else "IronCoffer"
			var visual: Node3D=Waterworks.visual(object) if object.kind in Waterworks.KINDS else bank.instance(family,module)
			root.add_child(visual)
			if object.kind in ["arca","cubus"]:
				# Standable tops must coincide with the mature support_height rule.
				var authored_size: Vector3=bank.dimensions(module)
				visual.scale.y=(18.0 if object.kind=="arca" else 20.0)/80/maxf(.01,authored_size.y)
			var canonical_material: String={"Book":"charta","Crate":"lignum","StoneCube":"lapis","IceCube":"glacies","IronSphere":"ferrum","WoodSphere":"lignum","StoneSphere":"lapis","WoodCoffer":"lignum","IronCoffer":"ferrum","TargetDummy":"lignum","IronDummy":"ferrum","Rope":"lignum","Barrier":"lignum","Brazier":"ferrum"}.get(module,"")
			if object.kind in Waterworks.KINDS:canonical_material={"unda":"aqua","rota":"ferrum","machina":"ferrum"}[object.kind]
			if object.substance!=canonical_material:bank.apply_substance(visual,object.substance)
			var dimensions: Vector3=bank.dimensions(module)*visual.scale
			_pick_area(root,object,Vector3(maxf(dimensions.x,object.size.x/80),1.4 if object.kind=="machina" else .7 if object.kind=="rota" else .1 if object.kind=="unda" else maxf(.12,dimensions.y),maxf(dimensions.z,object.size.y/80)))
			entity_views[id]=root;entity_stamps[id]=stamp
		var root: Node3D=entity_views[id]
		for area in root.get_children():
			if area is Area3D:area.collision_layer=2 if model.model_active else 0
		root.position=_point(object.global_position,object.height)
		if object.kind=="liber" and object.height<3:
			for zone in model.zones.values():
				if zone.has_point(object.global_position):root.position.y+=.12
		root.rotation.y=object.facing if object.kind=="liber" else 0
		root.scale=Vector3.ONE
		if object.kind=="funis":root.scale=Vector3(.6,.9,.6)
		if object.kind in Waterworks.KINDS:Waterworks.update(self,object,root)
		if object.kind!="unda" and (object.has_q("ardens") or object.has_q("gelidus") or object.has_q("magnes")):
			if not root.has_node("SemanticState"):
				var light:=OmniLight3D.new();light.name="SemanticState";light.position.y=.4;light.omni_range=1.2;light.light_energy=.65;root.add_child(light)
			root.get_node("SemanticState").light_color=Color(1,.26,.07) if object.has_q("ardens") else Color(.3,.7,1) if object.has_q("gelidus") else Color(.7,.4,1)
		elif root.has_node("SemanticState"):root.get_node("SemanticState").queue_free()
		_attach(root,"MagnetPoles",object.has_q("magnes"),Vector3(object.size.x/40,{"cubus":.25,"arca":.225}.get(object.kind,object.size.y/80)/.25,object.size.y/40))
		_attach(root,"AnchorBrackets",object.anchored and object.kind in ["cubus","arca"],Vector3(object.size.x/40,1,object.size.y/40))
		if not object.kind in ["funis","unda"]:
			# Anything a spell can take hold of sits in its own small pool of light.
			if not root.has_node("KeyLight"):
				var key:=OmniLight3D.new();key.name="KeyLight";key.position.y=.55;key.omni_range=1.25;key.light_energy=.5;key.shadow_enabled=false;root.add_child(key)
			root.get_node("KeyLight").visible=model.model_active
			root.get_node("KeyLight").light_color={"ferrum":Color(.72,.84,1),"glacies":Color(.45,.85,1),"lignum":Color(1,.80,.55),"lapis":Color(.95,.90,.80)}.get(object.substance,Color(1,.92,.75))
	for id in entity_views.keys():
		if not live.has(id):entity_views[id].queue_free();entity_views.erase(id);entity_stamps.erase(id)
	Waterworks.sync(self)
	for i in gates.size():gates[i].position.y=2.5*clampf(model.gates[i].open,0,1)
	for i in plates.size():plates[i].position.y=-.025 if model.plates[i].pressed else .015
	for i in braziers.size():braziers[i].get_child(braziers[i].get_child_count()-1).visible=model.braziers[i].lit
	if enemy_view != null:
		enemy_view.visible=model.enemy.alive
		enemy_view.position=_point(model.enemy.global_position,model.enemy.height)
		var h: Vector2=model.enemy.heading
		var facing:=1 if h.x<0 else 2 if h.x>0 else 3 if h.y<0 else 0
		enemy_view.sprite.play(("cast" if not model.enemy.chant.is_empty() else "walk" if model.enemy.velocity.length()>3 else "idle")+str(facing))

static var receded_materials:={}
func _receded(material: Material) -> Material:
	if not material is BaseMaterial3D:return material
	if not receded_materials.has(material):
		var dark: BaseMaterial3D=material.duplicate();dark.albedo_color=Color(dark.albedo_color.r*.62,dark.albedo_color.g*.62,dark.albedo_color.b*.66,dark.albedo_color.a)
		receded_materials[material]=dark
	return receded_materials[material]

func _focus(module: String) -> Node3D:
	var source: Node3D=load("res://assets/models/course_focus.glb").instantiate()
	var item: Node3D=source.find_child(module,true,false)
	item.get_parent().remove_child(item);source.free()
	item.set_meta("asset_bank","course_focus");item.set_meta("asset_module",module)
	return item

func _attach(root: Node3D, module: String, wanted: bool, size_: Vector3) -> void:
	var present: Node=root.get_node_or_null(module)
	if wanted and present==null:
		var item:=_focus(module);item.name=module;item.scale=size_;root.add_child(item)
	elif not wanted and present!=null:
		root.remove_child(present);present.queue_free()

func _pick_area(root: Node3D, entity, size_: Vector3) -> void:
	var area:=Area3D.new();area.collision_layer=2;area.collision_mask=0;area.set_meta("entity",entity);root.add_child(area)
	var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=size_;shape.shape=box;shape.position.y=size_.y/2;area.add_child(shape)

func update_occlusion(camera: Camera3D, player_pos: Vector3, npc_pos:=Vector3.INF) -> void:
	# Test neighboring rooms too: their north wall can be foreground in the shared hall.
	# Authored role/material batches keep floors independent from cutaway architecture.
	var subjects: Array[Vector3]=[player_pos+Vector3(0,.15,0),player_pos+Vector3(0,1.2,0)]
	if npc_pos.is_finite():subjects.append(npc_pos+Vector3(0,.7,0))
	if model.model_active:
		for object in model.objects:
			if is_instance_valid(object) and object.alive:subjects.append(global_position+_point(object.global_position,object.height)+Vector3(0,.15,0))
	for mesh in wall_meshes:
		var bounds: AABB=mesh.global_transform*mesh.get_aabb()
		var blocked:=false
		for subject in subjects:
			if bounds.intersects_segment(camera.global_position,subject)!=null:blocked=true;break
		mesh.visible=not blocked


