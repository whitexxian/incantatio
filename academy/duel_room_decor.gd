extends RefCounted
## Real authored furnishings in the original north boundary; shallow tabletop
## overhangs reach at most z=.72m, behind the original actor centre clearance.
## Does not change objects, collisions, AI, hit points, casts or win conditions.
const DETAILS="res://assets/models/duel_details.glb"

static func decorate(view: Node3D) -> void:
	if view.has_meta("duel_composed"):return
	view.set_meta("duel_composed",true)
	match str(view.desc.id):
		"d1":_practice_court(view)
		"d2":_greenhouse_exam(view)
		"d3":_graduation_theatre(view)

static func _practice_court(v: Node3D) -> void:
	# The original north edge is a half-row (0.615m), not an extra spectator aisle.
	# Narrow records station fits wholly in that pre-existing blocked strip.
	_furniture(v,"Desk_Study_A",Vector3(2.1,0,.50),Vector3(1,1.21,.45))
	_detail(v,"ObservationBench",Vector3(9.6,0,.43))
	_detail(v,"ObservationBench",Vector3(12.0,0,.43))
	v._decor("StudyTrinkets",Vector3(2.1,1.065,.50))
	v._decor("ReadingLamp",Vector3(.9,0,.50))
	_detail(v,"AcademyPennant",Vector3(4.6,2.95,.17))
	_detail(v,"AcademyPennant",Vector3(11.8,2.95,.17))
	_north_lights(v,[2.1,7.1,12.1],.85)

static func _greenhouse_exam(v: Node3D) -> void:
	# A real glazed horticultural screen, seed troughs and two observation stations.
	# The canonical hot/cold braziers and objects remain in the combat model.
	# Replace only this room's north-wall visual batches with the authored glazing.
	# Original collision/grid is retained, and side/foreground walls are untouched.
	for mesh in v.find_children("*","MeshInstance3D",true,false):
		if str(mesh.name).contains("_NorthWall_"):
			v.wall_meshes.erase(mesh);mesh.queue_free()
	for x in [1.75,5.25,8.75,12.25]:
		var bay: Node3D=_detail(v,"GreenhouseBay",Vector3(x,0,.09))
		bay.scale.x=1.16
	for x in [4.5,9.5]:_detail(v,"CultivationTrough",Vector3(x,0,.28))
	_furniture(v,"Alchemy_Workbench",Vector3(1.6,0,.25),Vector3(.75,.9,.42))
	_furniture(v,"Alchemy_Workbench",Vector3(12.4,0,.25),Vector3(.75,.9,.42))
	var kit: Node3D=v._decor("AlchemyKit",Vector3(1.6,.972,.24));kit.scale=Vector3.ONE*.68
	var cold: Node3D=v._decor("AlchemyKit",Vector3(12.4,.972,.24));cold.scale=Vector3.ONE*.68
	_pool(v,Vector3(1.6,1.9,.6),Color(1,.52,.22),1.0,2.6)
	_pool(v,Vector3(12.4,1.9,.6),Color(.40,.72,1),.9,2.6)
	for x in [4.5,9.5]:
		var light:=SpotLight3D.new();v.add_child(light)
		light.position=Vector3(x,3.0,.35)
		light.look_at_from_position(light.position,Vector3(x-.4,0,5.5))
		light.light_color=Color(.57,.72,.85);light.light_energy=1.5
		light.spot_range=8;light.spot_angle=40;light.shadow_enabled=true

static func _graduation_theatre(v: Node3D) -> void:
	# Shallow dais sits inside the original north blocked row. No new climb or stage.
	_detail(v,"AssessorDais",Vector3(7,0,.28))
	_furniture(v,"Teacher_Lectern",Vector3(7,.11,.46),Vector3(.95,1.12,.40))
	for x in [4.9,9.1]:
		_furniture(v,"Desk_Study_B",Vector3(x,.11,.50),Vector3(.76,1.085,.45))
		var trinkets: Node3D=v._decor("StudyTrinkets",Vector3(x,1.065,.50));trinkets.scale=Vector3.ONE*.7
	for x in [1.8,12.2]:_detail(v,"ObservationBench",Vector3(x,0,.43))
	for x in [1.8,5.7,8.3,12.2]:_detail(v,"ReviewDrape",Vector3(x,3.18,.54))
	_detail(v,"AcademyPennant",Vector3(7,3.15,.22))
	_north_lights(v,[2.0,7.0,12.0],.72)
	_pool(v,Vector3(7,2.0,1),Color(1,.73,.46),1.2,4.0)

static func _furniture(v: Node3D, module: String, point: Vector3, size_: Vector3) -> Node3D:
	var item: Node3D=v.bank.instance("furniture",module);v.add_child(item)
	item.name="Boundary"+module;item.position=point;item.scale=size_
	# The north blocked grid already owns collision. Adding a second body here
	# would alter reachable floor, AI movement or projectile contacts.
	return item

static func _detail(v: Node3D, module: String, point: Vector3) -> Node3D:
	var source: Node3D=load(DETAILS).instantiate()
	var original: Node=source.find_child(module,true,false)
	var item: Node3D=original.duplicate() if original != null else Node3D.new()
	item.transform=Transform3D.IDENTITY;item.name=module
	v.add_child(item);item.position=point;source.free();return item

static func _north_lights(v: Node3D, xs: Array, energy: float) -> void:
	for x in xs:
		v._decor("WallSconce",Vector3(x,1.75,.25))
		_pool(v,Vector3(x,2.05,.65),Color(1,.70,.43),energy,3.6)
		var light:=SpotLight3D.new();v.add_child(light)
		light.position=Vector3(x,2.9,.35)
		light.look_at_from_position(light.position,Vector3(x-.45,0,5.3))
		light.light_color=Color(.62,.60,.90);light.light_energy=1.2
		light.spot_range=8;light.spot_angle=37;light.shadow_enabled=true

static func _pool(v: Node3D, point: Vector3, color: Color, energy: float, radius: float) -> void:
	var light:=OmniLight3D.new();v.add_child(light);light.position=point
	light.light_color=color;light.light_energy=energy;light.omni_range=radius

static func decorate_hall(root: Node3D, bank: RefCounted) -> void:
	if root.has_meta("duel_hall_composed"):return
	root.set_meta("duel_hall_composed",true)
	# Public welcome room: directory at arrival; reading in east recess; observation
	# instrument at west recess. Central x=-2..2 spine remains entirely clear.
	_detail(root,"PublicDirectory",Vector3(3.1,0,11.0))
	_detail(root,"PublicArmillary",Vector3(6,0,8))
	for i in 4:
		var sign:=Label3D.new();root.add_child(sign)
		sign.name="DirectoryEntry"+str(i);sign.font=Game.font_ui
		sign.text=["学院导览","档案研习 · 西翼","元素磁学 · 北廊","课程记录 · 东侧"][i]
		sign.font_size=24;sign.pixel_size=.0038;sign.outline_size=0
		sign.modulate=Color(.15,.095,.05);sign.position=Vector3(3.1,1.59-i*.23,11.145)
	for z in [5.5,8.5]:
		var desk: Node3D=bank.instance("decor","StudyTrinkets");root.add_child(desk);desk.position=Vector3(12.5,.88,z)
		var lamp: Node3D=bank.instance("decor","ReadingLamp");root.add_child(lamp);lamp.position=Vector3(11.5,0,z)
		_pool(root,Vector3(12,1.8,z),Color(1,.72,.42),.65,3.2)
	_detail(root,"ObservationBench",Vector3(7.0,0,11.9))
	_detail(root,"ObservationBench",Vector3(10.0,0,11.9))
	var plant: Node3D=bank.instance("decor","Planter");root.add_child(plant);plant.position=Vector3(16.7,0,11.7)
	# No new static collision is introduced by this optional presentation hook.
