extends Node3D
## Standalone real-render review of room geometry and original rule objects.
const Model=preload("res://academy/model_world.gd")
const Bank=preload("res://academy/asset_bank.gd")
const Room=preload("res://academy/room_view.gd")
const Composition=preload("res://academy/alchemy_room_decor.gd")
var bank

func _ready() -> void:
	Preferences.persist=false
	bank=Bank.new()
	var environment:=WorldEnvironment.new();var env:=Environment.new()
	environment.environment=env;add_child(environment)
	env.background_mode=Environment.BG_COLOR;env.background_color=Color(.07,.09,.14)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(.61,.69,.88);env.ambient_light_energy=.25
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled=true;env.ssao_radius=.6;env.ssao_intensity=1.3
	env.glow_enabled=true;env.glow_intensity=.25
	var sun:=DirectionalLight3D.new();add_child(sun)
	sun.rotation_degrees=Vector3(-55,-30,0);sun.light_color=Color(1,.85,.64)
	sun.light_energy=.4;sun.shadow_enabled=true
	var camera:=Camera3D.new();add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation_degrees=Vector3(-55,-14,0);camera.make_current();camera.size=12.7
	for id in ["l4","l5","l6"]:
		var width: float={"l4":12.0,"l5":10.0,"l6":14.0}[id]
		var plane:=SubViewport.new();plane.size=Vector2i(2,2);plane.disable_3d=true
		plane.world_2d=World2D.new();plane.render_target_update_mode=SubViewport.UPDATE_DISABLED
		add_child(plane)
		var model=Model.new();plane.add_child(model)
		var wizard:=Wizard.new()
		var data: Dictionary=Levels.get_level(id).duplicate(true)
		data.scene_size=Vector2(width,8)
		model.build_model(data,wizard)
		var before: Array=model.obj_layer.get_children()
		var view=Room.new();add_child(view)
		var desc:={"id":id,"width":width,"depth":8.0,"origin":Vector3.ZERO,"entry_column":4.0}
		view.configure(desc,model,bank)
		# Erase only the generic preview furnishings before applying this composition.
		# Runtime integration skips generic furniture for these three room IDs.
		if not view.has_meta("alchemy_composed"):
			for child in view.get_children():
				if child.get_meta("asset_bank","")=="furniture":child.queue_free()
				if child.get_meta("asset_module","")=="RoomShell16x65":child.scale=Vector3(width/16,1,8/6.5)
			for child in model.obj_layer.get_children():
				if child is StaticBody2D and not child in before:child.queue_free()
			view.furniture_footprints.clear()
			Composition.decorate(view)
		var actor=load("res://academy/pixel_actor.gd").new();view.add_child(actor)
		var profile: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/siamese/manifest.json"))
		actor.setup(load("res://assets/characters/siamese/apprentice_64.png"),10,true,profile)
		actor.set_physics_process(false);actor.collision_layer=0;actor.collision_mask=0
		actor.sprite.position.y=actor.foot_offset_m/cos(deg_to_rad(55))
		actor.position=Vector3(model.player_spawn.x/80,0,model.player_spawn.y/80)
		for mm in view.find_children("*","MultiMeshInstance3D",true,false):
			if mm.has_method("restore_instances"):mm.restore_instances()
		var target:=Vector3(width/2,.8,4)
		camera.position=target+camera.basis.z*19
		for frame in 12:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var path: String="res://../../reports/academy/alchemy-"+id+"-render.png"
		get_viewport().get_texture().get_image().save_png(path)
		print("ALCHEMY_CAPTURE ",id," furniture_footprints=",view.furniture_footprints.size()," ",path)
		view.queue_free();plane.queue_free();wizard.queue_free()
		await get_tree().process_frame
	bank.dispose()
	get_tree().quit()
