extends RefCounted
## Three separate elemental compositions, without changing semantic rule objects.
## Authored bpy fixtures + original sample modules. Coordinates are local metres.

static func decorate(view: Node3D) -> void:
	if view.has_meta("elemental_composed"):return
	if not str(view.desc.id) in ["l7","l8","l9"]:return
	view.set_meta("elemental_composed",true)
	match str(view.desc.id):
		"l7":_thermal_room(view)
		"l8":_bridge_laboratory(view)
		"l9":_suspension_workshop(view)

static func _thermal_room(v: Node3D) -> void:
	# West work bay, a completely clear borrowing-fire lane at depth 4m,
	# then the two original wood/ice closures; neither aperture is widened.
	v._place_furniture("Alchemy_Workbench",Vector3(2.65,0,1.10),0)
	v._decor("AlchemyKit",Vector3(2.65,.97,1.10))
	v._place_furniture("Teacher_Lectern",Vector3(1.30,0,2.80),0)
	_fixture(v,"ThermalCabinet",Vector3(5.15,0,.78),Vector2(1.7,.73))
	_fixture(v,"ColdReceiver",Vector3(10.35,0,1.05),Vector2(1.55,.68))
	_asset(v,"CalibrationPanel",Vector3(10.30,0,.37))
	_north_lights(v,[1.9,7.6,10.6],.85)
	_pool(v,Vector3(3.6,1.8,1.6),Color(1,.64,.34),.45,3.0)
	_pool(v,Vector3(10.4,1.8,1.4),Color(.42,.66,.92),.6,3.0)
	# A restrained local reflection makes the original low ice block legible.
	var ice: Vector3=_rule_point(v,Vector2(940,260))
	_pool(v,ice+Vector3(0,.4,0),Color(.37,.63,.96),.55,1.35)

static func _bridge_laboratory(v: Node3D) -> void:
	# Every original pit cell stays open; the retaining wall is below grade.
	# No apparent bridge, railing or raised pad suggests a false third solution.
	_asset(v,"TrenchLiner",Vector3(5.25,0,.875))
	_darken_pit_bottom(v)
	v._place_furniture("Teacher_Lectern",Vector3(1.55,0,1.35),0)
	v._place_furniture("Desk_Study_B",Vector3(3.43,0,1.20),0)
	v._decor("StudyTrinkets",Vector3(3.43,.85,1.20))
	# ReadingLamp is a full-size floor fixture, with its anchor at the base.
	v._decor("ReadingLamp",Vector3(4.42,0,1.20))
	_asset(v,"CalibrationPanel",Vector3(6.56,0,.34))
	# The far bank is a quiet recovery/observation bay, not a second classroom.
	_fixture(v,"ColdReceiver",Vector3(10.45,0,1.15),Vector2(1.55,.68))
	_asset(v,"RopeToolRack",Vector3(11.1,0,.32))
	_north_lights(v,[2.55,10.2],.95)
	_pool(v,Vector3(6.55,-.6,4.0),Color(.20,.37,.63),.35,3.7)

static func _darken_pit_bottom(v: Node3D) -> void:
	# The original floor remains at PIT_BOTTOM. Distinguish that unsafe bottom
	# from the banks without adding a new surface, collider or traversable bridge.
	for floor_ in v.get_children():
		if not floor_ is MultiMeshInstance3D:continue
		if floor_.authored_transforms.is_empty():continue
		if floor_.authored_transforms[0].origin.y>-.8:continue
		var original: Material=floor_.multimesh.mesh.surface_get_material(0)
		if original is StandardMaterial3D:
			var dark: StandardMaterial3D=original.duplicate()
			dark.albedo_color*=Color(.12,.16,.24,1)
			dark.roughness=.94;dark.emission_enabled=false
			floor_.material_override=dark

static func _suspension_workshop(v: Node3D) -> void:
	# The y=1.72m sheave ends at the unchanged rope, not a floating fake beam.
	# Supports attach to north-wall boundary. No foreground post narrows prope,
	# fire-propagation, alternate crate or player routes around the weighing plate.
	var centre: Vector3=_rule_point(v,Vector2(660,260))
	_asset(v,"SuspensionRig",Vector3(centre.x,0,centre.z-3.2))
	_asset(v,"RopeToolRack",Vector3(2.55,0,.35))
	v._place_furniture("Alchemy_Workbench",Vector3(2.60,0,1.20),0)
	v._decor("StudyTrinkets",Vector3(2.6,.97,1.2))
	v._place_furniture("Teacher_Lectern",Vector3(1.40,0,3.0),0)
	build_live(v)
	_north_lights(v,[2.0,7.8,10.6],.8)
	_pool(v,Vector3(centre.x-.4,2.1,centre.z+.3),Color(1,.75,.45),.75,3.3)

static func build_live(v: Node3D) -> void:
	if str(v.desc.id)!="l9" or v.has_node("ElementalSling"):return
	# The existing live rope mesh starts at height 82px and extends upward. A
	# short visual sling fills the gap to the held coffer, following original state.
	var sling=load("res://art/elemental_sling.gd").new()
	sling.name="ElementalSling";sling.set_meta("live_mechanism",true)
	v.add_child(sling);sling.bind(v)

static func _rule_point(v: Node3D, point: Vector2) -> Vector3:
	var scaled: Vector2=point*v.model.scene_factor
	return Vector3(scaled.x/80,0,scaled.y/80)

static func _asset(v: Node3D, module: String, point: Vector3) -> Node3D:
	var packed: PackedScene=load("res://assets/models/elemental_details.glb")
	var source: Node3D=packed.instantiate()
	var item: Node3D=source.find_child(module,true,false)
	if item==null:
		push_error("Missing elemental module: "+module);source.free();return null
	item.get_parent().remove_child(item);source.free()
	v.add_child(item);item.position=point
	item.set_meta("asset_bank","elemental");item.set_meta("asset_module",module)
	return item

static func _fixture(v: Node3D, module: String, point: Vector3, footprint: Vector2) -> void:
	var rect:=Rect2(Vector2(point.x,point.z)*80-footprint*40,footprint*80)
	# Keep footprints observable through the same list used by shared route tests.
	for object in v.model.objects:
		if rect.grow(24).has_point(object.global_position):return
	_asset(v,module,point)
	var body:=StaticBody2D.new();body.name="ElementalFixtureFoot"
	body.collision_layer=1;v.model.obj_layer.add_child(body)
	var shape:=CollisionShape2D.new();var box:=RectangleShape2D.new()
	box.size=rect.size;shape.shape=box;shape.position=rect.get_center();body.add_child(shape)
	v.furniture_footprints.append(rect)

static func _north_lights(v: Node3D, positions: Array, energy: float) -> void:
	for x in positions:
		v._decor("WallSconce",Vector3(x,1.75,.40))
		_pool(v,Vector3(x,2.05,.77),Color(1,.69,.40),energy,3.6)
		var light:=SpotLight3D.new();v.add_child(light)
		light.position=Vector3(x,2.9,.30)
		light.look_at_from_position(light.position,Vector3(x-.45,0,5.6))
		light.light_color=Color(.58,.62,.92);light.light_energy=1.20
		light.spot_range=8;light.spot_angle=37;light.shadow_enabled=true

static func _pool(v: Node3D, point: Vector3, color: Color, energy: float, radius: float) -> void:
	var light:=OmniLight3D.new();v.add_child(light);light.position=point
	light.light_color=color;light.light_energy=energy;light.omni_range=radius
	light.shadow_enabled=false
