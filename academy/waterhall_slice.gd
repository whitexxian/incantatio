extends "res://academy/academy.gd"
## Independent entry; the academy's production scene and save remain untouched.
const StudyWorld=preload("res://academy/waterhall_world.gd")
const StudyView=preload("res://academy/waterhall_view.gd")
const StudyCourse=preload("res://academy/waterhall_course.gd")
const StudyUI=preload("res://academy/waterhall_interface.gd")
var architecture: Dictionary
var study_view
var checkpoint:=Vector2.ZERO

func _ready() -> void:
	var args:=OS.get_cmdline_user_args()
	test_mode="--waterhall-test" in args or "--waterhall-capture" in args
	scripted=test_mode
	Preferences.persist=not test_mode;Game.save_to_disk=false
	save_path="user://waterhall_study.json"
	Game.reset_progress()
	for word in Game.known_words_for("d3"):known[word]=true
	for word in ["aqua","rota","funis","fluens"]:known[word]=true
	Game.save.slots=["muta hic in gelidus","trahe rota ad hic","iace sphaera ad hic","solve hic"]
	wand_drawn=false
	architecture=JSON.parse_string(FileAccess.get_file_as_string("res://art/waterhall_manifest.json"))
	bank=Bank.new();current_id="waterhall_study"
	model_host=Node.new();add_child(model_host)
	var viewport:=SubViewport.new();viewport.size=Vector2i(2,2);viewport.disable_3d=true;viewport.world_2d=World2D.new()
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED;viewport.gui_disable_input=true;model_host.add_child(viewport)
	model=StudyWorld.new();viewport.add_child(model)
	player_model=Wizard.new();model.build_study(architecture,player_model)
	checkpoint=model.player_spawn
	model.level["objectives"]=[{"text":"恢复西工作跨的检修闸","done":false},{"text":"停止主机房的傀儡","done":false}]
	model.level["hints"]=["检修闸由西侧轮座驱动。先观察流道、轴座和可移动的水轮。", "上层检修廊通向西外梯。南门释放索控制尾水上的公共回程桥。", "主机依靠水轮供能。冻结水或处理水轮都能改变它的运转状态；投掷物仍沿真实空间飞行。"]
	models[current_id]=model
	descriptors[current_id]={"id":current_id,"origin":Vector3.ZERO,"width":26.0,"depth":32.0,"entry_column":20,"chapter":1}
	state=StudyCourse.new();add_child(state);state.configure(current_id,model);state.active=true;states[current_id]=state
	state.feedback.connect(func(text):if ui!=null:ui.toast(text))
	state.spell_effect.connect(_spell_effect);state.player_lost.connect(_on_player_lost)
	player_model.cast_finished.connect(_on_cast)
	player_model.cast_failed.connect(func(_who,msg):if ui!=null:ui.toast(msg))
	player_model.display_name=Story.HERO;player_model.invincible=false;player_model.mana_regen=30
	_build_environment()
	study_view=StudyView.new();add_child(study_view);study_view.configure(descriptors[current_id],model,bank);views[current_id]=study_view
	player_view=Actor.new();add_child(player_view)
	var profile: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/siamese/manifest.json"))
	player_view.setup(load("res://assets/characters/siamese/apprentice_64.png"),10,true,profile)
	player_view.set_physics_process(false);player_view.collision_layer=0;player_view.collision_mask=0
	player_view.sprite.position.y=player_view.foot_offset_m/cos(deg_to_rad(55))
	study_view.actor_sprite=player_view.sprite
	mentor=Actor.new();add_child(mentor);mentor.setup(load("res://assets/characters/hd/mentor_48.png"),2,false)
	mentor.set_physics_process(false);mentor.collision_layer=0;mentor.collision_mask=0
	mentor.sprite.position.y=mentor.foot_offset_m/cos(deg_to_rad(55));mentor_pos=Vector3(2.1,0,11.1);mentor.position=mentor_pos
	camera=Camera3D.new();add_child(camera);camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=11.2;camera.near=.1;camera.far=100;camera.rotation_degrees=Vector3(-55,0,0);camera.make_current()
	ui=StudyUI.new();ui.setup(self);add_child(ui)
	if not test_mode:
		var payload: Dictionary=Store.load_file(save_path)
		if not payload.is_empty():
			_restore_snapshot(payload)
			Game.save.slots=payload.get("slots",Game.save.slots)
			state.observed=payload.get("observed",{});wand_drawn=payload.get("wand",true)
	select_slot(0);model.set_active(true);ready_to_play=true;_sync_player(1,true)
	if test_mode:
		var driver=load("res://academy/waterhall_runtime_check.gd").new();add_child(driver);driver.call_deferred("run",self)
	else:ui.announce("旧水工库","主机房建筑样段 · 施法距离试验 5.25 m")

func _physics_process(delta: float) -> void:
	if not ready_to_play:return
	if not scripted:player_model.move_input=Vector2.ZERO if overlay else Input.get_vector("game_left","game_right","game_up","game_down")
	if save_delay>=0:
		save_delay-=delta
		if save_delay<0:save_progress(false)

func _process(delta: float) -> void:
	if not ready_to_play:return
	_sync_player(delta)
	if not overlay and not scripted:_update_aim()
	study_view.sync();study_view.update_occlusion(camera,player_view.position)
	if not overlay:_update_preview()
	spell_visuals.update_preview(self)

func _sync_player(delta: float, instant:=false) -> void:
	var p: Vector2=player_model.position/SCALE
	player_view.position=Vector3(p.x,player_model.height/SCALE,p.y)
	var h: Vector2=player_model.heading
	var facing:=1 if h.x<0 else 2 if h.x>0 else 3 if h.y<0 else 0
	var action: String="cast" if not player_model.chant.is_empty() or player_model.cast_recovery>0 else "walk" if player_model.velocity.length()>3 else "idle"
	player_view.sprite.play(action+str(facing))
	player_view.sprite.modulate=Color(1,.6,.6) if player_model.hurt_flash>0 else Color(.7,.85,1) if player_model.has_q("gelidus") else Color.WHITE
	var target:=player_view.position+Vector3(0,.4,0)
	var desired:=target+Vector3(0,12,12/tan(deg_to_rad(55)))
	camera.position=desired if instant else camera.position.lerp(desired,1-exp(-delta*7))

func _update_aim() -> void:
	if not player_model.chant.is_empty():aim=player_model.chant.hic;return
	var mouse:=get_viewport().get_mouse_position();var origin:=camera.project_ray_origin(mouse)
	var direction:=camera.project_ray_normal(mouse)
	var query:=PhysicsRayQueryParameters3D.create(origin,origin+direction*100,6);query.collide_with_areas=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	model.clear_aim_surface()
	if hit.is_empty():return
	if hit.collider.has_meta("entity"):
		var entity=hit.collider.get_meta("entity")
		if is_instance_valid(entity):aim=entity.draw_bounds().get_center();return
	var p: Vector3=hit.position;aim=Vector2(p.x,p.z)*SCALE
	model.set_aim_surface(aim,p.y*SCALE)

func set_overlay(value: bool) -> void:
	overlay=value;player_model.move_input=Vector2.ZERO;model.set_active(not value);state.active=not value

func interaction_prompt() -> String:
	return "与检修导师交谈" if player_view!=null and player_view.position.distance_to(mentor_pos)<1.8 else ""

func interact() -> void:
	if interaction_prompt().is_empty():return
	ui.show_dialogue("检修导师",["先到西侧检修跨看看水流与轮座。外侧楼梯和上层检修廊都可以走，机关状态会保留。", "主机房有仍在运转的傀儡。先观察动力，再决定如何停机。南门附近的释放索连接尾水回程桥。"])

func _on_player_lost() -> void:
	player_model.alive=true;player_model.hp=player_model.max_hp;player_model.mana=player_model.max_mana
	player_model.chant={};player_model.quals.clear();player_model.substance="caro";return_to_entrance()
	if ui!=null:ui.toast("在检修入口恢复 · 机关状态保留")

func return_to_entrance() -> void:
	player_model.position=checkpoint;player_model.height=0;player_model.vertical_speed=0;player_model.velocity=Vector2.ZERO;player_model.chant={}
	_sync_player(1,true)

func save_progress(feedback:=true) -> void:
	if not ready_to_play or test_mode:return
	var payload:={"schema":1,"room":Store.capture_room(model,state.stats,state.finished),"player":Store.capture_wizard(player_model),"slots":Game.save.slots,"observed":state.observed,"wand":wand_drawn}
	payload.object_tags={}
	for object in model.objects:
		if not is_instance_valid(object) or not object.alive:continue
		payload.object_tags[str(object.get_meta(Store.UID_META,""))]={"event":object.get_meta("event",""),"original_id":object.get_meta("original_id",""),"size":Store._encode(object.size)}
	var error:=Store.save_file(save_path,payload)
	if feedback:ui.toast("建筑样段进度已保存" if error==OK else "保存失败："+error_string(error))

func _restore_snapshot(payload: Dictionary) -> void:
	Store.restore_room(model,payload.get("room",{}));Store.restore_wizard(player_model,payload.get("player",{}))
	for object in model.objects:
		var tags: Dictionary=payload.get("object_tags",{}).get(str(object.get_meta(Store.UID_META,"")),{})
		for key in ["event","original_id"]:object.set_meta(key,tags.get(key,""))
		if tags.has("size"):
			object.size=Store._decode(tags.size)
			if object.shape_node.shape is RectangleShape2D:object.shape_node.shape.size=object.size
