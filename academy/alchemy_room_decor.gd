extends RefCounted
## Individually authored room compositions. Existing GLB meshes only; no rule changes.
## Positions are room-local metres (canonical rule pixels are adapted by the model).

static func decorate(view: Node3D) -> void:
	if view.has_meta("alchemy_composed"):return
	view.set_meta("alchemy_composed",true)
	match str(view.desc.id):
		"l4": _mass_laboratory(view)
		"l5": _material_store(view)
		"l6": _throwing_gallery(view)

static func _mass_laboratory(v: Node3D) -> void:
	# West = material reference and supervised work. East = secure result inspection.
	# The book -> plate -> gate path at z=4 remains the visual and physical centre.
	v._place_furniture("Library_West_North",Vector3(.72,0,1.95),0)
	v._place_furniture("Alchemy_Workbench",Vector3(5.35,0,1.18),0)
	v._decor("AlchemyKit",Vector3(5.35,.97,1.18))
	v._place_furniture("Teacher_Lectern",Vector3(2.35,0,1.30),0)
	v._place_furniture("Desk_Study_A",Vector3(2.55,0,6.35),0)
	v._place_furniture("Desk_Study_A_chair",Vector3(2.55,0,7.08),0)
	v._decor("StudyTrinkets",Vector3(2.55,.88,6.35))
	v._decor("ReadingLamp",Vector3(1.4,0,6.32))
	v._place_furniture("Desk_Study_B",Vector3(10.20,0,1.68),0)
	v._place_furniture("Desk_Study_B_chair",Vector3(10.20,0,2.43),0)
	v._decor("StudyTrinkets",Vector3(10.20,.88,1.68))
	v._decor("Planter",Vector3(10.85,0,6.45))
	_north_lighting(v,[2.4,5.7,10.1],.95)
	_warm_pool(v,Vector3(2.0,1.65,6.3),.65,2.8)

static func _material_store(v: Node3D) -> void:
	# The original one-cell opening is the only transfer point. Furnish the two
	# perimeter bays, leaving a wide approach on both sides of the iron crate.
	v._place_furniture("Alchemy_Workbench",Vector3(2.7,0,1.05),0)
	v._decor("AlchemyKit",Vector3(2.7,.97,1.05))
	v._place_furniture("Library_West_North",Vector3(.68,0,3.5),0)
	v._place_furniture("Desk_Study_A",Vector3(3.6,0,6.85),0)
	v._decor("StudyTrinkets",Vector3(3.6,.85,6.85))
	v._decor("ReadingLamp",Vector3(3.03,0,6.85))
	v._place_furniture("Library_West_South",Vector3(9.32,0,2.25),PI)
	v._place_furniture("Alchemy_Workbench",Vector3(7.35,0,1.1),0)
	v._decor("AlchemyKit",Vector3(7.35,.97,1.1))
	v._place_furniture("Desk_Study_B",Vector3(7.55,0,6.45),0)
	v._place_furniture("Desk_Study_B_chair",Vector3(7.55,0,7.16),0)
	v._decor("StudyTrinkets",Vector3(7.55,.88,6.45))
	v._decor("Planter",Vector3(.95,0,6.55))
	_north_lighting(v,[2.7,7.4],.9)
	_warm_pool(v,Vector3(1.9,1.65,6.8),.65,2.5)

static func _throwing_gallery(v: Node3D) -> void:
	# A quiet instructor / ammunition inspection alcove west of the projectiles.
	# Three original targets remain alone in the east half of the room. No static
	# duplicate books, spheres or dummies can be confused with the live targets.
	v._place_furniture("Library_West_North",Vector3(.72,0,1.72),0)
	v._place_furniture("Teacher_Lectern",Vector3(2.20,0,1.15),0)
	v._place_furniture("Desk_Study_A",Vector3(3.65,0,6.75),0)
	v._place_furniture("Desk_Study_A_chair",Vector3(3.65,0,7.40),0)
	v._decor("StudyTrinkets",Vector3(3.65,.85,6.75))
	v._decor("ReadingLamp",Vector3(1.1,0,6.75))
	# Actual stone modules make a low, continuous safety backstop, not three
	# unrelated pedestals. It is behind the targets and outside all firing lanes.
	for z in [1.1,3.05,5.0,6.95]:
		var backstop: Node3D=v.bank.instance("modules","FullWall2")
		v.add_child(backstop);backstop.name="SafetyBackstop"
		backstop.position=Vector3(13.55,0,z);backstop.rotation.y=PI/2
		backstop.scale=Vector3(.975,.36,.7)
		for mesh in backstop.find_children("*","MeshInstance3D",true,false):
			v.wall_meshes.append(mesh)
	_north_lighting(v,[2.3,7.0,11.7],.95)
	_warm_pool(v,Vector3(1.7,1.65,6.7),.65,2.7)

static func _north_lighting(v: Node3D, positions: Array, energy: float) -> void:
	# Reuse original fixtures and the sample warm/cool balance; leave the ceiling
	# over task objects empty so the silhouette and targeting remain unobstructed.
	for x in positions:
		v._decor("WallSconce",Vector3(x,1.75,.42))
		_warm_pool(v,Vector3(x,2.05,.8),energy,3.7)
		var light:=SpotLight3D.new();v.add_child(light)
		light.position=Vector3(x,2.9,.35)
		light.look_at_from_position(light.position,Vector3(x-.45,0,5.4))
		light.light_color=Color(.58,.62,.92);light.light_energy=1.25
		light.spot_range=8;light.spot_angle=37;light.shadow_enabled=true

static func _warm_pool(v: Node3D, pos: Vector3, energy: float, radius: float) -> void:
	var light:=OmniLight3D.new();v.add_child(light);light.position=pos
	light.light_color=Color(1,.68,.38);light.light_energy=energy
	light.omni_range=radius;light.shadow_enabled=false

