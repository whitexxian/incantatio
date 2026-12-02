extends RefCounted
## L10–L12 authored spatial compositions, room-local metres. Rendering only;
## original zones, 51px ledge, pit, anchored magnet and conjured wall stay canonical.

static func decorate(v: Node3D) -> void:
	if v.has_meta("advanced_composed"):return
	v.set_meta("advanced_composed",true)
	match str(v.desc.id):
		"l10":_sorting_room(v)
		"l11":_magnetic_workshop(v)
		"l12":_conjuration_lab(v)

static func _sorting_room(v: Node3D) -> void:
	# Quiet north service bench; paired classification bays flank a clear centre.
	v._place_furniture("Library_West_North",Vector3(.68,0,1.55),0)
	v._place_furniture("Alchemy_Workbench",Vector3(5.1,0,1.10),0)
	v._decor("AlchemyKit",Vector3(5.1,.97,1.10))
	v._place_furniture("Desk_Study_B",Vector3(9.9,0,1.35),0)
	v._decor("StudyTrinkets",Vector3(9.9,.88,1.35))
	v._decor("ReadingLamp",Vector3(11.10,0,1.32))
	v._place_furniture("Desk_Study_A",Vector3(1.65,0,6.75),0)
	v._place_furniture("Desk_Study_A_chair",Vector3(1.65,0,7.40),0)
	v._decor("StudyTrinkets",Vector3(1.65,.88,6.75))
	v._decor("Planter",Vector3(11.0,0,6.65))
	# Replace the generic raised trays with flush measured inlays. All original
	# zone bounds remain unchanged; spheres can slide freely across the line.
	for child in v.get_children():
		if child.get_meta("asset_module","")=="ReturnTray":child.hide()
	for key in v.model.zones:
		var r: Rect2=v.model.zones[key]
		var c:=Vector3(r.get_center().x/80,.014,r.get_center().y/80)
		var size_:=Vector2(r.size.x/80,r.size.y/80)
		var color_:=Color(.63,.39,.10) if key=="Z" else Color(.12,.39,.55)
		var m:=_material(color_,.6,.4)
		for side in [-1.0,1.0]:
			_box(v,"SortingInlay_"+key, c+Vector3(side*size_.x/2,0,0),Vector3(.045,.016,size_.y),m)
			_box(v,"SortingInlay_"+key, c+Vector3(0,0,side*size_.y/2),Vector3(size_.x,.016,.045),m)
		# Material chips are mounted on the north end of each inlay, not targets.
		for i in 3:
			_box(v,"SortingScale_"+key,c+Vector3(-.24+i*.24,0,-size_.y/2-.10),Vector3(.12,.018,.055),m)
	_lighting(v,[2.35,6.1,10.3])

static func _magnetic_workshop(v: Node3D) -> void:
	# West: supervised low floor and clear box approach. East: raised inspection
	# deck at exactly 51/80m, no stairs or false walkable ramp added.
	v._place_furniture("Library_West_North",Vector3(.68,0,1.8),0)
	v._place_furniture("Alchemy_Workbench",Vector3(3.20,0,1.05),0)
	v._decor("AlchemyKit",Vector3(3.20,.97,1.05))
	v._place_furniture("Desk_Study_A",Vector3(3.65,0,6.65),0)
	v._place_furniture("Desk_Study_A_chair",Vector3(3.65,0,7.32),0)
	v._decor("ReadingLamp",Vector3(.85,0,6.65))
	v._decor("StudyTrinkets",Vector3(3.65,.85,6.65))
	var height_: float=float(v.model.level.ledge.height)/80
	var edge: float=float(v.model.level.ledge.column)*.5*v.model.scene_factor.x
	var depth_: float=v.model.level.stage_region.end.y/80 if v.model.level.has("stage_region") else 5.538461538
	var width_: float=v.desc.width
	for child in v.get_children():
		if child.get_meta("asset_module","")=="PitEdgeHalf":child.hide()
	var dark:=_material(Color(.16,.17,.20),.92,0)
	var cap:=_material(Color(.53,.48,.38),.85,0)
	var mortar:=_material(Color(.25,.25,.26),.96,0)
	# Solid undercroft and a continuous pale lip establish the physical height.
	# The top remains the original height tiles. No physical colliders are added.
	_box(v,"MagneticDeckSolid",Vector3((edge+width_)/2-.008,height_/2-.025,depth_/2),Vector3(width_-edge,height_-.05,depth_-.1),dark)
	_box(v,"MagneticDeckLip",Vector3(edge+.052,height_-.030,depth_/2),Vector3(.14,.07,depth_-.10),cap)
	_box(v,"MagneticDeckFrontLip",Vector3((edge+width_)/2,height_-.030,depth_-.025),Vector3(width_-edge,.07,.14),cap)
	# Sparse horizontal joints on the west-facing dark retaining face.
	for y in [.16,.34,.51]:
		_box(v,"MagneticDeckCourse",Vector3(edge-.014,y,depth_/2),Vector3(.012,.009,depth_-.14),mortar)
		_box(v,"MagneticDeckFrontCourse",Vector3((edge+width_)/2,y,depth_-.043),Vector3(width_-edge,.009,.018),mortar)
	# Staggered recessed joints make the exposed south face read as masonry.
	for row in 3:
		for i in 5:
			var x:=edge+.35+i*.75+(.36 if row%2 else 0.0)
			if x<width_-.1:_box(v,"MagneticDeckFrontJoint",Vector3(x,.08+row*.18,depth_-.039),Vector3(.014,.15,.02),dark)
	# An instructor desk occupies the northern raised bay, away from the original
	# magnet and exit. The two live props remain the only experiment objects.
	v._place_furniture("Desk_Study_B",Vector3(10.25,0,1.35),0)
	v._decor("StudyTrinkets",Vector3(10.25,height_+.88,1.35))
	v._decor("ReadingLamp",Vector3(11.45,height_,1.35))
	for object in v.model.objects:
		if object.anchored and object.kind=="cubus" and object.substance=="ferrum":
			var pos:=Vector3(object.position.x/80,height_+.015,object.position.y/80)
			_box(v,"MagnetAnchoringSocket",pos,Vector3(.54,.03,.54),dark)
			for x in [-.24,.24]:_box(v,"MagnetClamp",pos+Vector3(x,.045,0),Vector3(.055,.09,.44),cap)
	_lighting(v,[2.4,6.1,10.3])

static func _conjuration_lab(v: Node3D) -> void:
	# West preparation bay / open excavation / east解除 test chamber. The pit
	# receives no floor, bridge, rug or decoration that suggests a valid support.
	v._place_furniture("Library_West_North",Vector3(.68,0,1.9),0)
	v._place_furniture("Alchemy_Workbench",Vector3(2.75,0,1.08),0)
	v._decor("AlchemyKit",Vector3(2.75,.97,1.08))
	v._place_furniture("Desk_Study_A",Vector3(3.30,0,6.75),0)
	v._place_furniture("Desk_Study_A_chair",Vector3(3.30,0,7.38),0)
	v._decor("StudyTrinkets",Vector3(3.30,.85,6.75))
	v._decor("ReadingLamp",Vector3(.65,0,6.45))
	v._place_furniture("Desk_Study_B",Vector3(10.4,0,1.45),0)
	v._decor("StudyTrinkets",Vector3(10.4,.88,1.45))
	v._decor("Planter",Vector3(11.25,0,6.65))
	# Vertical wall downstands make the excavation read as an actual void.
	# All geometry stays within canonical pit cells x=12..16 and below y=0.
	var left: float=12*.5*v.model.scene_factor.x
	var right: float=17*.5*v.model.scene_factor.x
	var far: float=.5*v.model.scene_factor.y
	var near: float=6*v.model.scene_factor.y
	var dark:=_material(Color(.10,.12,.16),.96,0)
	for x in [left+.035,right-.035]:
		_box(v,"ExcavationWall",Vector3(x,-.72,(far+near)/2),Vector3(.07,1.40,near-far),dark)
	for z in [far+.035,near-.035]:
		_box(v,"ExcavationEnd",Vector3((left+right)/2,-.72,z),Vector3(right-left,1.40,.07),dark)
	# The actual -120px pit floor remains at its original altitude, with a dark
	# excavation material so it cannot resemble an ordinary playable stone lane.
	for mm in v.find_children("*","MultiMeshInstance3D",true,false):
		if mm.get("authored_transforms")!=null and not mm.authored_transforms.is_empty():
			if mm.authored_transforms[0].origin.y<-.5:mm.material_override=dark
	# Fine coping is on the existing banks; it never reaches over the void.
	var edge_mat:=_material(Color(.44,.39,.32),.9,0)
	for x in [left-.07,right+.07]:
		_box(v,"ExcavationCoping",Vector3(x,-.005,(far+near)/2),Vector3(.12,.04,near-far),edge_mat)
	_lighting(v,[2.2,7.3,10.3])

static func _lighting(v: Node3D, xs: Array) -> void:
	for x in xs:
		v._decor("WallSconce",Vector3(x,1.75,.42))
		var warm:=OmniLight3D.new();v.add_child(warm)
		warm.position=Vector3(x,2.05,.8);warm.light_color=Color(1,.69,.39)
		warm.light_energy=.95;warm.omni_range=3.4;warm.shadow_enabled=false
		var cool:=SpotLight3D.new();v.add_child(cool)
		cool.position=Vector3(x,2.9,.32)
		cool.look_at_from_position(cool.position,Vector3(x-.45,0,5.6))
		cool.light_color=Color(.58,.64,.94);cool.light_energy=1.25
		cool.spot_range=8;cool.spot_angle=37;cool.shadow_enabled=true

static func _material(color_: Color, roughness_: float, metallic_: float) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=color_;m.roughness=roughness_;m.metallic=metallic_;return m

static func _box(v: Node3D, name_: String, pos: Vector3, size_: Vector3, mat: Material) -> MeshInstance3D:
	var item:=MeshInstance3D.new();item.name=name_
	var mesh:=BoxMesh.new();mesh.size=size_;item.mesh=mesh;item.material_override=mat
	v.add_child(item);item.position=pos;return item
