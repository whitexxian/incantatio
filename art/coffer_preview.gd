extends Node3D
## Real GPU review, fixed academy camera. Near and actual-room-scale evidence.
var source: Node3D
var coffers: Array[Node3D]=[]

func _ready() -> void:
	Preferences.persist=false
	var world:=WorldEnvironment.new();var env:=Environment.new();world.environment=env;add_child(world)
	env.background_mode=Environment.BG_COLOR;env.background_color=Color(.07,.09,.14)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(.61,.69,.88);env.ambient_light_energy=.25
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled=true;env.ssao_radius=.6;env.ssao_intensity=1.3
	var sun:=DirectionalLight3D.new();add_child(sun)
	sun.rotation_degrees=Vector3(-55,-30,0);sun.light_color=Color(1,.85,.64)
	sun.light_energy=.4;sun.shadow_enabled=true
	var lamp:=OmniLight3D.new();add_child(lamp);lamp.position=Vector3(-1,2,1)
	lamp.light_color=Color(1,.72,.44);lamp.light_energy=1.2;lamp.omni_range=7
	var fill:=OmniLight3D.new();add_child(fill);fill.position=Vector3(2,1.5,-1)
	fill.light_color=Color(.58,.62,.92);fill.light_energy=.7;fill.omni_range=6
	var floor_:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=Vector3(16,.08,12)
	floor_.mesh=mesh;floor_.position.y=-.04
	var mat:=StandardMaterial3D.new();mat.albedo_color=Color(.20,.18,.16);mat.roughness=.88
	floor_.material_override=mat;add_child(floor_)
	source=load("res://assets/models/coffer_assets.glb").instantiate()
	for i in 2:
		var module: Node3D=source.find_child("WoodCoffer" if i==0 else "IronCoffer",true,false).duplicate()
		module.transform=Transform3D.IDENTITY;add_child(module)
		module.position=Vector3(-.43 if i==0 else .43,0,0);coffers.append(module)
		var box:=AABB();var initial:=true
		for part in module.find_children("*","MeshInstance3D",true,false):
			var bounds: AABB=module.global_transform.affine_inverse()*part.global_transform*part.get_aabb()
			if initial:box=bounds;initial=false
			else:box=box.merge(bounds)
		print("COFFER_GODOT_SIZE ",module.name," ",box.size," floor=",box.position.y," root_identity=true")
	var camera:=Camera3D.new();add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.rotation_degrees=Vector3(-55,-14,0)
	camera.make_current();camera.position=Vector3(0,.1,0)+camera.basis.z*15
	for pass_ in ["close","game-scale"]:
		camera.size=1.65 if pass_=="close" else 10.8
		for frame in 16:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://../../reports/academy/coffer-"+pass_+".png")
		print("COFFER_CAPTURE ",pass_," camera_size=",camera.size)
	source.free();source=null;coffers.clear()
	for child in get_children():child.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()
