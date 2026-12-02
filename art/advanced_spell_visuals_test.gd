extends Node3D
## Independent contract tests + optional real GPU sample. No academy hook required.
const Visuals=preload("res://academy/spell_visuals.gd")
const Model=preload("res://academy/model_world.gd")
const Bank=preload("res://academy/asset_bank.gd")
const Room=preload("res://academy/room_view.gd")
var host
var controller
var bank
var view
var checks:=0
var known: Dictionary={}

class Harness extends Node3D:
	var model
	var descriptors: Dictionary={}
	var player_model
	var preview: Dictionary={}
	var overlay:=false
	var wand_drawn:=true
	var transitioning:=false

func _check(ok: bool, message: String) -> void:
	if not ok:push_error("SPELL_VISUALS_CHECK_FAILED "+message);get_tree().quit(1)
	assert(ok,message);checks+=1

func _plan(text: String, point:=Vector2(400,320)) -> Dictionary:
	var parsed:=SpellParser.parse(text,known,[])
	_check(parsed.ok,"parse "+text)
	return Magic.plan(parsed.ast,host.model,host.player_model,point)

func _events() -> Array:
	return host.get_children().filter(func(n):return n.get_meta("spell_event",false) and not n.is_queued_for_deletion())

func _clear_events() -> void:
	for event in _events():event.queue_free()

func _ready() -> void:
	Preferences.persist=false
	# This is a visual test; keep unrelated audio playback out of exit cleanup.
	Sfx.muted=true;Music.stop();Music.stream=null
	for word in Lex.WORDS:known[word]=true
	host=Harness.new();add_child(host)
	var plane:=SubViewport.new();plane.size=Vector2i(2,2);plane.world_2d=World2D.new();plane.disable_3d=true
	plane.render_target_update_mode=SubViewport.UPDATE_DISABLED;add_child(plane)
	var model=Model.new();plane.add_child(model)
	var wizard:=Wizard.new();var data: Dictionary=Levels.get_level("l10").duplicate(true)
	data.scene_size=Vector2(12,8);model.build_model(data,wizard)
	model.obj_layer.add_child(wizard);wizard.world=model;wizard.position=model.player_spawn
	wizard.set_physics_process(false)
	host.model=model;host.player_model=wizard
	var origin:=Vector3(20,0,-12);host.descriptors={"l10":{"origin":origin}}
	controller=Visuals.new()
	var single:=_plan("trahe sphaera ad hic")
	_check(single.ok and single.targets.size()==1,"actual single plan")
	var target=single.targets[0];target.height=40
	host.preview=single;controller.update_preview(host)
	var mark: Node3D=controller.preview_items[0].root
	_check(mark.get_meta("plan_target")==target.get_instance_id(),"preview uses actual target id")
	_check(mark.position.is_equal_approx(origin+Vector3(target.position.x/80,.525,target.position.y/80)),"preview uses physical height and resident origin")
	target.height=0
	host.overlay=true;controller.update_preview(host);_check(not controller.preview_root.visible,"overlay hides preview")
	host.overlay=false;host.wand_drawn=false;controller.update_preview(host);_check(not controller.preview_root.visible,"empty hand hides preview")
	host.wand_drawn=true;host.transitioning=true;controller.update_preview(host);_check(not controller.preview_root.visible,"transition hides preview")
	host.transitioning=false
	var group:=_plan("trahe omnis ferrum ad hic")
	host.preview=group;controller.update_preview(host)
	_check(group.targets.size()==3,"canonical iron target group")
	for i in group.targets.size():_check(controller.preview_items[i].root.get_meta("plan_target")==group.targets[i].get_instance_id(),"group target "+str(i))
	var invalid:=_plan("trahe liber")
	_check(not invalid.ok,"missing target plan fails")
	Visuals.emit_effect(host,invalid,wizard);_check(_events().is_empty(),"failure emits no effect")
	target.anchored=true
	var blocked:=_plan("trahe hic ad ego",target.position)
	Visuals.emit_effect(host,blocked,wizard);_check(_events().is_empty(),"anchored target emits no moving success")
	host.preview=blocked;controller.update_preview(host)
	_check(not controller.preview_items[0].dots[0].visible,"blocked target has no direction flow")
	target.anchored=false
	var extras: Array=[]
	for i in 20:
		var extra=model.spawn_object("sphaera","lignum",Vector2(280+i*4,490));extra.set_physics_process(false);extra.freeze=true;extras.append(extra)
	var many:=_plan("leva omnis sphaera")
	host.preview=many;controller.update_preview(host)
	_check(controller.preview_items.filter(func(item):return item.root.visible).size()==16,"preview target cap16")
	Visuals.emit_effect(host,many,wizard)
	_check(_events()[0].cues.size()==16,"effect target cap16")
	for extra in extras:model.objects.erase(extra);extra.queue_free()
	_clear_events();await get_tree().process_frame
	var create:=_plan("crea lapis cubus super ego")
	_check(create.ok,"creation plan")
	Visuals.emit_effect(host,create,wizard)
	_check(is_equal_approx(_events()[0].cues[0].point.y,.8375),"super creation height uses caster0 +67px")
	_clear_events();await get_tree().process_frame
	# A temporary copied-grid pit fixture checks the execute() frozen-pit rule;
	# restore it before any actual room render.
	var old_row: String=model.grid[6]
	model.grid[6]=old_row.substr(0,12)+"~"+old_row.substr(13)
	var frozen_create:=_plan("crea lapis gelidus ad hic",Vector2(375,320))
	_check(frozen_create.ok,"frozen pit recipe plan")
	host.preview=frozen_create;controller.update_preview(host)
	_check(is_equal_approx(controller.preview_items[0].root.position.y,.1375),"frozen pit creation previews height9px")
	model.grid[6]=old_row
	for word in ["ferrum","ardens","gelidus","magnes","gravis","levis"]:
		var mutation:=_plan("muta sphaera in "+word)
		var old_material: String=mutation.targets[0].substance
		var old_quals: Dictionary=mutation.targets[0].quals.duplicate()
		Visuals.emit_effect(host,mutation,wizard)
		_check(_events().back().cues[0].mode==("muta" if word=="ferrum" else word),"material/state cue "+word)
		_check(mutation.targets[0].substance==old_material and mutation.targets[0].quals==old_quals,"visual does not apply "+word)
		_clear_events();await get_tree().process_frame
	var thrown:=_plan("iace sphaera ab ego")
	Visuals.emit_effect(host,thrown,wizard)
	_check(_events()[0].cues[0].mode=="iace" and not _events()[0].cues[0].direction.is_zero_approx(),"throw direction cue")
	_clear_events();await get_tree().process_frame
	var created=model.spawn_object("cubus","lapis",Vector2(400,300),{"conjured":true,"height":45})
	var solve:=_plan("solve hic",created.draw_bounds().get_center())
	_check(solve.ok and solve.targets[0]==created,"solve actual conjured target")
	Magic.execute(solve,model,wizard);Visuals.emit_effect(host,solve,wizard)
	_check(_events().size()==1 and _events()[0].cues[0].target==null,"destroyed solve target uses safe snapshot")
	await get_tree().process_frame
	_clear_events();await get_tree().process_frame
	for i in 7:Visuals.emit_effect(host,group,wizard)
	_check(_events().size()==4,"rapid cast event cap4")
	await get_tree().create_timer(.85).timeout
	_check(_events().is_empty(),"effects automatically removed")
	host.preview=single;controller.update_preview(host)
	controller.dispose();await get_tree().process_frame
	_check(host.find_child("SpellTargetPreview",false,false)==null,"preview dispose cleans root")
	print("SPELL_VISUALS_CHECKS ",checks," PASS")
	if "--spell-visual-capture" in OS.get_cmdline_user_args():await _capture(origin)
	else:
		controller.dispose();host.queue_free();plane.queue_free()
		await get_tree().process_frame
		get_tree().quit()

func _capture(origin: Vector3) -> void:
	bank=Bank.new()
	var environment:=WorldEnvironment.new();var env:=Environment.new();environment.environment=env;add_child(environment)
	env.background_mode=Environment.BG_COLOR;env.background_color=Color(.07,.09,.14)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color(.61,.69,.88);env.ambient_light_energy=.25
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;env.ssao_enabled=true;env.ssao_radius=.6;env.ssao_intensity=1.3
	var sun:=DirectionalLight3D.new();add_child(sun);sun.rotation_degrees=Vector3(-55,-30,0)
	sun.light_color=Color(1,.85,.64);sun.light_energy=.4;sun.shadow_enabled=true
	view=Room.new();host.add_child(view)
	view.configure({"id":"l10","width":12.0,"depth":8.0,"origin":origin,"entry_column":4.0},host.model,bank)
	var actor=load("res://academy/pixel_actor.gd").new();host.add_child(actor)
	var profile: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/siamese/manifest.json"))
	actor.setup(load("res://assets/characters/siamese/apprentice_64.png"),10,true,profile)
	actor.set_physics_process(false);actor.collision_layer=0;actor.collision_mask=0
	actor.sprite.position.y=actor.foot_offset_m/cos(deg_to_rad(55))
	actor.position=origin+Vector3(host.player_model.position.x/80,0,host.player_model.position.y/80)
	var camera:=Camera3D.new();add_child(camera);camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation_degrees=Vector3(-55,-14,0);camera.size=11.5;camera.make_current()
	camera.position=origin+Vector3(6,.7,4)+camera.basis.z*19
	for mm in view.find_children("*","MultiMeshInstance3D",true,false):
		if mm.has_method("restore_instances"):mm.restore_instances()
	for i in 16:await get_tree().process_frame
	var p:=_plan("leva omnis sphaera")
	host.preview=p
	host.model.set_active(true);host.player_model.set_physics_process(false)
	Magic.execute(p,host.model,host.player_model);Visuals.emit_effect(host,p,host.player_model)
	controller=Visuals.new();actor.sprite.play("cast0")
	await get_tree().create_timer(.24).timeout
	controller.update_preview(host);view.sync();RenderingServer.force_draw()
	var path:="res://reports/academy/advanced-spell-visuals-gpu.png"
	get_viewport().get_texture().get_image().save_png(path)
	print("SPELL_VISUALS_GPU ",path," actual levitation + target preview")
	controller.dispose();_clear_events();bank.dispose()
	host.queue_free();await get_tree().process_frame
	get_tree().quit()

func _process(_delta: float) -> void:
	if is_instance_valid(view):view.sync()
