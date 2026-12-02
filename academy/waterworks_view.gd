extends RefCounted
## Presentation of chapter-one terrain in a room view: water and ice, wheels and
## their sockets, drawbridges, the golem, and the fittings of an old waterworks.
## Nothing here decides rules; it reads the room's rule plane every frame.
const KIT := "res://assets/models/waterworks.glb"
const KINDS := ["unda","rota","machina"]
static var materials := {}
static var architecture_kit: Node3D
static var kit: Node3D

static func _material(key: String) -> StandardMaterial3D:
	if materials.has(key):return materials[key]
	var made := StandardMaterial3D.new()
	match key:
		"still":
			made.albedo_color = Color(.055,.20,.28,1.0)
			# Opaque calm surface: the bed mortar must not read as stripes in water.
			made.roughness = .16
			made.metallic = .2
		"flow":
			var noise := FastNoiseLite.new()
			noise.frequency = .06
			var ramp := Gradient.new()
			ramp.offsets = PackedFloat32Array([0,.55,1])
			ramp.colors = PackedColorArray([Color(.10,.42,.56),Color(.20,.62,.74),Color(.80,.95,1)])
			var texture := NoiseTexture2D.new()
			texture.noise = noise
			texture.color_ramp = ramp
			texture.seamless = true
			texture.width = 128
			texture.height = 128
			made.albedo_texture = texture
			made.albedo_color = Color(1,1,1,.9)
			made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			made.roughness = .1
			made.uv1_triplanar = true
			made.uv1_world_triplanar = true
			made.uv1_scale = Vector3(.9,.9,.9)
			made.emission_enabled = true
			made.emission = Color(.10,.35,.45)
			made.emission_energy_multiplier = .35
		"ice":
			made.albedo_color = Color(.78,.90,.97)
			made.roughness = .22
			made.emission_enabled = true
			made.emission = Color(.35,.55,.70)
			made.emission_energy_multiplier = .25
		"pit":
			made.albedo_color = Color(.10,.12,.16)
			made.roughness = .96
	materials[key] = made
	return made

static func part(module: String) -> Node3D:
	if not is_instance_valid(kit):kit = load(KIT).instantiate()
	var item: Node3D = kit.find_child(module,true,false).duplicate()
	item.name = module
	item.transform = Transform3D.IDENTITY
	return item

static func visual(object) -> Node3D:
	if object.kind == "unda":
		var mesh := BoxMesh.new()
		mesh.size = Vector3(.5,1,.5)
		var body := MeshInstance3D.new()
		body.mesh = mesh
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return body
	var item := part("WaterWheel" if object.kind == "rota" else "Golem")
	if object.kind == "rota":item.rotation.y = PI/2
	return item

static func update(view: Node3D, object, root: Node3D) -> void:
	var body: Node3D = root.get_child(0)
	match object.kind:
		"unda":
			var cell := Vector2i((object.global_position/40.0).floor())
			var iced: bool = object.has_q("gelidus")
			body.material_override = _material("ice" if iced else "flow" if view.model.flowing.has(cell) else "still")
			# Ice comes up flush with the floor; open water sits a little below the bank.
			body.scale.y = .375 if iced else .30
			body.position.y = -.1875 if iced else -.225
		"rota":
			var spin: Node3D = body.get_node_or_null("Spin")
			if spin != null and view.model.plates.any(func(plate):return plate.get("socket",false) and plate.pressed and plate.rect.has_point(object.global_position)):
				spin.rotate_x(view.get_process_delta_time()*2.6)
		"machina":
			var running: bool = view.model.golem_powered()
			for i in 3:
				var armour: Node3D = body.get_node_or_null("Armor_%d"%(i+1))
				if armour != null:armour.visible = object.hp_threshold > 2.5-i
			if not root.has_node("EyeLight"):
				var light := OmniLight3D.new()
				light.name = "EyeLight"
				light.position = Vector3(0,1.3,.4)
				light.omni_range = 2.6
				light.shadow_enabled = false
				root.add_child(light)
			var eye: OmniLight3D = root.get_node("EyeLight")
			eye.light_color = Color(1,.45,.15) if running else Color(.35,.6,.8)
			eye.light_energy = (1.6+3.0*object.flash) if running else .5
			# It leans in before a throw, and sags when the wheel stops.
			body.rotation.x = lerp_angle(body.rotation.x,deg_to_rad(-9.0 if view.model.golem_windup > 0.0 else 0.0 if running else 7.0),.2)
	# Flowing water is one shared material: slide it once per frame, whoever asks.
	_material("flow").uv1_offset = Vector3(0,0,Time.get_ticks_msec()/1000.0*.35)

static func mechanisms(view: Node3D) -> void:
	var decks: Array = []
	var wood: Material = view.bank.material_for("lignum")
	for bridge in view.model.bridges:
		var rect: Rect2 = bridge.rect
		var length := rect.size.x/80.0
		var deck := Node3D.new()
		deck.set_meta("live_mechanism",true)
		view.add_child(deck)
		deck.position = Vector3(rect.end.x/80.0,.035,rect.get_center().y/80.0)
		var count := int(rect.size.y/40.0)*2
		for i in count:
			var plank := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(length+.1,.06,rect.size.y/80.0/count-.02)
			plank.mesh = mesh
			plank.material_override = wood
			plank.position = Vector3(-(length+.1)/2,0,(i+.5-count/2.0)*rect.size.y/80.0/count)
			deck.add_child(plank)
		deck.rotation.z = 0.0 if bridge.down else deg_to_rad(-72)
		decks.append(deck)
	view.set_meta("decks",decks)

static func sync(view: Node3D) -> void:
	var decks: Array = view.get_meta("decks",[])
	for i in decks.size():
		var target := 0.0 if view.model.bridges[i].down else deg_to_rad(-72)
		decks[i].rotation.z = move_toward(decks[i].rotation.z,target,view.get_process_delta_time()*3.2)

static func socket(view: Node3D, plate: Dictionary) -> Node3D:
	var item := part("AxleSocket")
	item.rotation.y = PI/2
	return item

static func decorate(view: Node3D) -> void:
	var id := str(view.desc.id)
	var model = view.model
	for x in [4.5,11.5]:
		view._decor("WallSconce",Vector3(x,1.75,.4))
		_light(view,Vector3(x,2.0,.8),Color(1,.68,.40),.9,3.6)
	_light(view,Vector3(8,2.6,3.6),Color(.40,.72,.82),.9,9.0)
	var heads := {}
	for cell in model.water_sources:heads[cell.y] = heads.get(cell.y,[])+[cell.x]
	for row in heads:
		var columns: Array = heads[row]
		var arch := part("InletArch")
		view.add_child(arch)
		arch.position = Vector3((columns.min()+columns.max()+1)*.25,0,.3)
	for x in ([10.0,14.0] if id != "w7" else [4.0]):
		var pipe := part("PipeRun4")
		view.add_child(pipe)
		pipe.position = Vector3(x,.35 if id != "w7" else .9,.3)
	for point in [Vector3(15.3,0,.9),Vector3(15.3,0,5.7),Vector3(.7,0,5.7)]:
		view._place_furniture("Desk_Study_A_chair",point,0,part("Barrel"))
	match id:
		"w1":
			for x in [1.5,4.0,10.5,13.0]:view._decor("Planter",Vector3(x,0,.9))
			_light(view,Vector3(7.5,2.2,3.2),Color(.55,.9,.7),.8,5.0)
		"w4":
			for bridge in model.bridges:
				# The gap is a cut channel: line its sides so it reads as a drop, not a hole.
				var west: float = 13*.5
				var east: float = 18*.5
				for x in [west+.035,east-.035]:_box(view,Vector3(x,-.72,3.25),Vector3(.07,1.4,5.5))
				for z in [.535,5.965]:_box(view,Vector3((west+east)/2,-.72,z),Vector3(east-west,1.4,.07))
				for mm in view.find_children("*","MultiMeshInstance3D",true,false):
					if mm.get("authored_transforms") != null and not mm.authored_transforms.is_empty() and mm.authored_transforms[0].origin.y < -.5:mm.material_override = _material("pit")
		"w7":
			_light(view,Vector3(12,2.4,3.4),Color(1,.5,.25),.8,7.0)

static func _light(view: Node3D, point: Vector3, color: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	view.add_child(light)
	light.position = point
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false

static func _box(view: Node3D, point: Vector3, size_: Vector3) -> void:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size_
	item.mesh = mesh
	item.material_override = _material("pit")
	view.add_child(item)
	item.position = point

static func architecture(module: String) -> Node3D:
	if not is_instance_valid(architecture_kit):architecture_kit=load("res://assets/models/waterworks_architecture.glb").instantiate()
	var found: Node3D=architecture_kit.find_child(module,true,false)
	var made: Node3D=found.duplicate();made.transform=Transform3D.IDENTITY
	made.set_meta("asset_bank","waterworks_architecture");made.set_meta("asset_module",module)
	return made

static func wall(module: String) -> Node3D:
	var wrapper:=Node3D.new()
	var made:=architecture("PumpCutWall4" if module.begins_with("South") else "PumpWall4")
	wrapper.add_child(made);made.scale.x=.5 if module.ends_with("2") else 1.0
	return wrapper

static func dispose() -> void:
	if is_instance_valid(kit):kit.free()
	if is_instance_valid(architecture_kit):architecture_kit.free()
	kit=null;architecture_kit=null;materials.clear()
