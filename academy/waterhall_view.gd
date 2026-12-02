extends "res://academy/room_view.gd"
const Grounds = preload("res://academy/grounds.gd")
## Architecture-first study. No ASCII shell or generic room floor is constructed.
var structure: Node3D
var architecture: Dictionary
var cut_groups: Array = []
var bridge_mesh: Node3D
var bridge_base := Transform3D.IDENTITY
var bridge_aim: StaticBody3D
var study_water_materials := {}
var actor_sprite: SpriteBase3D

func configure(description: Dictionary, world: World, assets: RefCounted) -> void:
	desc=description;model=world;bank=assets
	architecture=JSON.parse_string(FileAccess.get_file_as_string("res://art/waterhall_manifest.json"))
	structure=load("res://assets/models/waterhall.glb").instantiate();add_child(structure)
	for key in architecture.occlusion_groups:
		var group: Dictionary=architecture.occlusion_groups[key]
		var meshes: Array=[]
		for name_ in group.nodes:
			var node=structure.find_child(name_,true,false)
			if node is MeshInstance3D:meshes.append(node)
			elif node!=null:meshes.append_array(node.find_children("*","MeshInstance3D",true,false))
		cut_groups.append({"role":group.role,"meshes":meshes,"id":key})
		if key=="BridgeDeck":
			bridge_mesh=structure.find_child(key,true,false)
			if bridge_mesh!=null:bridge_base=bridge_mesh.transform
	# Pipework hung beneath the north gallery belongs to the gallery's cut, not to the walls.
	var hung: Array=structure.find_children("*UnderNorthGallery*","MeshInstance3D",true,false)
	if not hung.is_empty():cut_groups.append({"role":"gallery","meshes":hung,"id":"GalleryUnderside"})
	# Aim against the real support planes, including the upper gallery.
	for surface in architecture.surfaces:
		var plane:=_aim_floor(surface.rect,float(surface.height))
		if surface.has("conditional"):bridge_aim=plane;plane.collision_layer=0
	for stair in architecture.stairs:
		var path: Array=stair.path_xyz
		for i in range(path.size()-1):
			var a: Array=path[i];var b: Array=path[i+1]
			if is_equal_approx(a[1],b[1]):continue
			for k in 8:
				var t: float=(k+.5)/8.0
				var z: float=lerpf(a[2],b[2],t)
				_aim_floor([a[0]-stair.width/2,z-absf(b[2]-a[2])/16,stair.width,absf(b[2]-a[2])/8],lerpf(a[1],b[1],t))
	for gate in model.gates:
		var visual: Node3D=bank.instance("props","Gate");add_child(visual)
		visual.position=_point(gate.rect.get_center())
		visual.rotation.y=0 if gate.rect.size.x>gate.rect.size.y else PI/2
		visual.scale.x=maxf(.5,maxf(gate.rect.size.x,gate.rect.size.y)/80/1.5)
		gates.append(visual)
	for plate in model.plates:
		var visual: Node3D=Waterworks.socket(self,plate) if plate.get("socket",false) else bank.instance("props","Plate")
		add_child(visual);visual.position=_point(plate.rect.get_center());plates.append(visual)
	# Practical light pools follow the work areas. No per-room flat fill.
	for p in [Vector3(3.5,2.7,5.0),Vector3(3.5,2.7,12.0),Vector3(11,3.6,6),Vector3(21,3.6,6),Vector3(12,3.6,16)]:
		var light:=OmniLight3D.new();add_child(light);light.position=p
		light.light_color=Color(1,.75,.45);light.light_energy=1.8;light.omni_range=6.8;light.shadow_enabled=true
	# North clerestory: cool daylight raking down the hall, weaker than the lamps.
	var north:=OmniLight3D.new();add_child(north);north.position=Vector3(14,4,2)
	north.light_color=Color(.52,.68,.86);north.light_energy=1.3;north.omni_range=13
	# The machine is the room's subject: one hooded lamp over the wheel and its golem.
	var socket: Array=architecture.anchors.wheel_socket
	var boss: Array=architecture.anchors.boss
	var lamp:=SpotLight3D.new();add_child(lamp)
	lamp.position=Vector3((socket[0]+boss[0])/2-1.2,4.4,(socket[2]+boss[2])/2+1.6)
	lamp.look_at_from_position(lamp.position,Vector3((socket[0]+boss[0])/2,0,(socket[2]+boss[2])/2))
	lamp.light_color=Color(1,.82,.56);lamp.light_energy=4.0;lamp.spot_range=8.0;lamp.spot_angle=26;lamp.spot_angle_attenuation=.6;lamp.shadow_enabled=true
	_build_setting()
	# This hall's races run under a working machine: knock the shared moving-water
	# texture back to slate-teal so it reads as water without out-shining the wheel.
	var flow: StandardMaterial3D=Waterworks._material("flow")
	flow.albedo_color=Color(.30,.40,.44,.92);flow.emission_energy_multiplier=.08
	model.steam_released.connect(_steam)
	sync()

## The yard the hall stands in: lawn up to the walls, a flagged apron round the
## west stair and the forecourt, a hedge line and lamps. Nothing here is walkable;
## it only replaces the void past the building's edge.
func _build_setting() -> void:
	var source: Node3D=load(Grounds.KIT).instantiate()
	var grass: Material=Grounds._lawn_material()
	for rect in [Rect2(-90,-90,180,89.2),Rect2(-90,32,180,60),Rect2(-90,-.8,86.4,32.8),Rect2(26.8,-.8,63.2,32.8)]:Grounds._grass(self,grass,rect)
	# Flagged apron between the outer stair and the lawn.
	var x:=-3.4
	while x < 0.0:
		var z:=13.6
		while z < 32.0:
			var slab: Node3D=Grounds._place(source,self,"Pavers2",Vector3(x+1.0,-.03,z+1.0))
			slab.scale=Vector3(minf(1.0,(-x)/2.0),1,1)
			for mesh in slab.find_children("*","MeshInstance3D",true,false):mesh.material_override=_apron()
			z+=2.0
		x+=2.0
	# Lawn runs under the apron too, so joints between slabs never open onto nothing.
	Grounds._grass(self,grass,Rect2(-3.6,-.8,3.6,32.8))
	var rng:=RandomNumberGenerator.new();rng.seed=1207
	for i in 9:
		Grounds._place(source,self,"Cypress",Vector3(-7.5+rng.randf_range(-.4,.4),0,1.0+i*3.8),rng.randf()*TAU,rng.randf_range(.92,1.1))
		Grounds._place(source,self,"Cypress",Vector3(30.5+rng.randf_range(-.4,.4),0,1.0+i*3.8),rng.randf()*TAU,rng.randf_range(.92,1.1))
	for i in 7:Grounds._place(source,self,"GardenTree",Vector3(-2.0+i*5.0+rng.randf_range(-.6,.6),0,-5.0+rng.randf_range(-.8,.8)),rng.randf()*TAU,rng.randf_range(.95,1.15))
	for x2 in [2.0,6.0,18.0,22.0]:Grounds._place(source,self,"Hedge2",Vector3(x2,0,33.2))
	for p in [Vector3(-4.2,0,14.5),Vector3(-4.2,0,26.0),Vector3(10.0,0,33.4),Vector3(16.0,0,33.4)]:Grounds._lamp(source,self,p)
	source.free()

var apron_material: StandardMaterial3D
func _apron() -> StandardMaterial3D:
	# Weathered flags, a step darker than the hall's dressed stone.
	if apron_material==null:
		apron_material=StandardMaterial3D.new();apron_material.albedo_color=Color(.30,.27,.24);apron_material.roughness=.95
	return apron_material

func _aim_floor(rect: Array, y: float) -> StaticBody3D:
	var body:=StaticBody3D.new();body.collision_layer=4;body.collision_mask=0;add_child(body)
	body.position=Vector3(rect[0]+rect[2]/2,y-.025,rect[1]+rect[3]/2)
	var collision:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(rect[2],.05,rect[3]);collision.shape=box;body.add_child(collision)
	return body

func update_occlusion(camera: Camera3D, player_pos: Vector3, npc_pos:=Vector3.INF) -> void:
	var inside: bool=Rect2(0,0,26,20).has_point(Vector2(player_pos.x,player_pos.z))
	for group in cut_groups:
		var role: String=group.role
		var wall_cut:=false
		if role in ["foreground_wall","equipment_partition"]:
			for mesh in group.meshes:
				var bounds: AABB=mesh.global_transform*mesh.get_aabb()
				if _blocks_actor(bounds,camera,player_pos):wall_cut=true;break
		for mesh in group.meshes:
			var cut: bool=role=="roof" and inside
			if role in ["foreground_wall","equipment_partition"]:cut=wall_cut
			if role=="gallery":
				var bounds: AABB=mesh.global_transform*mesh.get_aabb()
				cut=_blocks_actor(bounds,camera,player_pos)
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if cut else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _blocks_actor(bounds: AABB, camera: Camera3D, feet: Vector3) -> bool:
	# Billboard pixels rise along camera-up, not world-up. Test the actual
	# orthographic screen silhouette on the sprite's depth plane.
	var depth_offset:=0.0
	var forward: Vector3=-camera.global_basis.z
	if is_instance_valid(actor_sprite):depth_offset=(actor_sprite.global_position-feet).dot(forward)
	for row in 15:
		var height: float=.04+row*.1
		for x in [-.3,0,.3]:
			var target: Vector3=feet+camera.global_basis.y*height+camera.global_basis.x*x+forward*depth_offset
			var screen: Vector2=camera.unproject_position(target)
			var eye: Vector3=camera.project_ray_origin(screen)
			if bounds.grow(.04).intersects_segment(eye,target)!=null:return true
	return false

func sync() -> void:
	super.sync()
	# Model water uses the same frozen surface plane as collision; beds remain deep.
	for obj in model.objects:
		if not is_instance_valid(obj) or obj.kind!="unda" or not entity_views.has(obj.get_instance_id()):continue
		var root: Node3D=entity_views[obj.get_instance_id()]
		root.position.y=0
		var body: MeshInstance3D=root.get_child(0)
		if not obj.has_q("gelidus") and body.material_override==Waterworks._material("flow"):
			if not study_water_materials.has("flow"):
				# Untextured slate-teal: the shared ripple texture glares under the north light
				# and out-shines the machine the race drives.
				var flow: StandardMaterial3D=body.material_override.duplicate()
				flow.albedo_texture=null;flow.albedo_color=Color(.13,.21,.25);flow.roughness=.3;flow.metallic=0.0
				flow.emission_enabled=true;flow.emission=Color(.05,.12,.15);flow.emission_energy_multiplier=.35
				flow.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
				study_water_materials.flow=flow
			body.material_override=study_water_materials.flow
	if bridge_mesh!=null and not model.bridges.is_empty():
		bridge_mesh.transform=bridge_base
		bridge_mesh.rotate_x(0 if model.bridges[0].down else deg_to_rad(75))
	if bridge_aim!=null:bridge_aim.collision_layer=4 if model.bridges[0].down else 0

func _steam(_area: Rect2) -> void:
	for nozzle in architecture.steam_nozzles:
		var emitter:=GPUParticles3D.new();emitter.amount=28;emitter.lifetime=1.8;emitter.one_shot=true;emitter.explosiveness=.45
		var p: Array=nozzle.position;emitter.position=Vector3(p[0],p[1],p[2]);emitter.visibility_aabb=AABB(Vector3(-2,-2,-2),Vector3(4,4,6))
		var motion:=ParticleProcessMaterial.new();motion.direction=Vector3(0,-.25,.97);motion.spread=30;motion.gravity=Vector3(0,.3,0)
		motion.initial_velocity_min=1.0;motion.initial_velocity_max=2.0;motion.scale_min=.2;motion.scale_max=.65
		var gradient:=Gradient.new();gradient.set_color(0,Color(.7,.78,.8,.18));gradient.set_color(1,Color(.7,.78,.8,0))
		var ramp:=GradientTexture1D.new();ramp.gradient=gradient;motion.color_ramp=ramp;emitter.process_material=motion
		var shape:=SphereMesh.new();shape.radius=.5;shape.height=1;shape.radial_segments=8;shape.rings=4
		var material:=StandardMaterial3D.new();material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;material.vertex_color_use_as_albedo=true;material.albedo_color=Color(.7,.78,.8,.5);material.roughness=1
		shape.material=material;emitter.draw_pass_1=shape;add_child(emitter)
		emitter.finished.connect(emitter.queue_free)
