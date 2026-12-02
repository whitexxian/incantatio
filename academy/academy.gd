extends Node3D
## One visible world and one player; each resident room owns its original rule plane.
const Model = preload("res://academy/model_world.gd")
const Course = preload("res://academy/course_state.gd")
const Topology = preload("res://academy/topology.gd")
const Store = preload("res://academy/academy_store.gd")
const Bank = preload("res://academy/asset_bank.gd")
const Actor = preload("res://academy/pixel_actor.gd")
const Interface = preload("res://academy/academy_ui.gd")
const RoomView = preload("res://academy/room_view.gd")
const SampleView = preload("res://academy/sample_room_view.gd")
const BakedView = preload("res://academy/baked_room_view.gd")
const SpellVisuals = preload("res://academy/spell_visuals.gd")
const Story = preload("res://academy/story.gd")
const Chapter = preload("res://academy/chapter1.gd")
var chapter: Node3D
var story_seen := {}
var spell_visuals := SpellVisuals.new()
const SCALE := 80.0
const CAM_YAW := 0.0
var bank: RefCounted
var models := {}
var states := {}
var views := {}
var descriptors := {}
var room_snapshots := {}
var hall
var model
var state
var current_id := "entrance"
var player_model: Wizard
var player_view: CharacterBody3D
var camera: Camera3D
var ui
var known := {}
var preview := {}
var equipped_parse := {}
var equipped_spell := ""
var slot_index := 0
var wand_drawn := true
var overlay := false
var scripted := false
var transitioning := false
var ready_to_play := false
var aim := Vector2.ZERO
var save_path := "user://academy_progress_v2.json"
var test_mode := false
var prototype := false
var save_delay := -1.0
var lock_cooldown := 0.0
var model_host: Node
var hall_view: Node3D
var target_marker: Node3D
var guide_marker: Node3D
var mentor_pos := Vector3(3.0,0,4.4)
var mentor
var load_payload := {}
var sealed_doors := {}
var hall_occluders: Array = []

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--waterhall" in args:
		# Second entry of the packaged build: the waterwheel hall study.
		get_tree().change_scene_to_file.call_deferred("res://academy/waterhall_slice.tscn")
		return
	prototype = "--prototype" in args
	test_mode = "--dev-baseline-test" in args or "--issue-test" in args or "--chapter-test" in args or "--academy-test" in args or "--academy-capture" in args or "--restore-test" in args or "--layout-export" in args
	scripted = test_mode
	if test_mode:
		Preferences.persist=false
		save_path="res://../../reports/academy/chapter-test-save.json" if "--chapter-test" in args else "res://../../reports/academy/capture-state.json" if "--academy-capture" in args else "res://../../reports/academy/test-save.json"
		if "--dev-baseline-test" in args:save_path="res://../../reports/academy/issues-20261201/dev-baseline-save.json"
		if not "--restore-test" in args:Game.reset_progress()
	if "--chapter1" in args and not test_mode:save_path="user://academy_chapter1_dev.json"
	if not test_mode or "--restore-test" in args:load_payload=Store.load_file(save_path)
	if "--dev-baseline-test" in args or ("--chapter1" in args and not test_mode and load_payload.is_empty()):load_payload=Store.load_file("res://dev/prologue_completed.json")
	if not load_payload.is_empty():
		Game.save=load_payload.get("progress",Game.save)
		known=load_payload.get("learned",{})
		room_snapshots=load_payload.get("rooms",{})
		slot_index=int(load_payload.get("slot",0))
		wand_drawn=load_payload.get("wand",true)
		story_seen=load_payload.get("story",{})
	bank=Bank.new()
	model_host=Node.new();model_host.name="ResidentRuleWorlds";add_child(model_host)
	player_model=Wizard.new()
	hall=_new_model("hall")
	hall.build_corridor(player_model,_regions())
	model=hall
	player_model.cast_finished.connect(_on_cast)
	player_model.died.connect(func(_wizard):call_deferred("_on_player_lost"))
	player_model.cast_failed.connect(func(_who,msg):ui.toast(msg) if ui != null else null)
	_build_environment()
	_build_hall()
	for desc in Topology.rooms(prototype):_build_room(desc)
	if not prototype:
		for desc in Chapter.rooms():_build_room(desc)
		chapter=Chapter.new();add_child(chapter);chapter.setup(self)
	if "--chapter1" in args or "--chapter-test" in args or "--dev-baseline-test" in args:
		# Development entry: the prologue counts as finished, nothing in chapter one does.
		for id in Levels.order():
			Game.save.done[id]=true
			states[id].finished=true
			if room_snapshots.has(id):room_snapshots[id].finished=true
		if models.has("l2") and models.l2.north_lock:models.l2.north_lock.set_deferred("disabled",true)
		for word in Game.known_words_for("d3"):known[word]=true
		story_seen.opening=true
	player_view=Actor.new();player_view.name="SiameseApprentice";add_child(player_view)
	var profile: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/siamese/manifest.json"))
	player_view.setup(load("res://assets/characters/siamese/apprentice_64.png"),10,true,profile)
	player_view.set_physics_process(false);player_view.collision_layer=0;player_view.collision_mask=0
	player_view.sprite.position.y=player_view.foot_offset_m/cos(deg_to_rad(55))
	mentor=Actor.new();mentor.name="ResidentMentor";add_child(mentor)
	mentor.setup(load("res://assets/characters/hd/mentor_48.png"),2,false)
	mentor.set_physics_process(false);mentor.collision_layer=0;mentor.collision_mask=0
	mentor.sprite.position.y=mentor.foot_offset_m/cos(deg_to_rad(55))
	camera=Camera3D.new();camera.name="AcademyCamera55";add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=10.5
	camera.near=.1;camera.far=90;camera.rotation_degrees=Vector3(-55,CAM_YAW,0);camera.make_current()
	ui=Interface.new();ui.setup(self);add_child(ui)
	if not load_payload.is_empty():
		var id: String=load_payload.get("current","entrance")
		if models.has(id):_transfer(id,Vector2.ZERO,false)
		Store.restore_wizard(player_model,load_payload.get("player",{}))
		player_model.world=model
		player_model.chant={}
	player_model.display_name=Story.HERO
	select_slot(slot_index)
	_sync_player(1.0,true)
	ready_to_play=true
	if "--dev-baseline-test" in args:
		var tester=load("res://academy/tests.gd").new();add_child(tester);tester.call_deferred("run",self)
	elif "--issue-test" in args:
		var issue_tester=load("res://academy/issue_rules_tests.gd").new();add_child(issue_tester);issue_tester.call_deferred("run",self)
	elif "--chapter-test" in args:
		var chapter_tester=load("res://academy/chapter_tests.gd").new();add_child(chapter_tester);chapter_tester.call_deferred("run",self)
	elif "--academy-test" in args or "--restore-test" in args:
		var tester=load("res://academy/tests.gd").new();add_child(tester);tester.call_deferred("run",self)
	elif "--academy-capture" in args:
		var capture=load("res://academy/capture.gd").new();add_child(capture);capture.call_deferred("run",self)
	elif "--layout-export" in args:
		var exporter=load("res://academy/export_layout.gd").new();add_child(exporter);exporter.call_deferred("run",self)
	else:
		ui.announce(Story.TITLE,Story.CHAPTER)
		if not story_seen.has("opening"):
			story_seen.opening=true
			ui.show_dialogue("",Story.OPENING)

func _regions() -> Array[Rect2]:
	var regions:=Topology.hall_regions(3 if prototype else 15)
	if not prototype:regions.append_array(Chapter.hall_regions())
	return regions

func _new_model(id: String):
	var viewport:=SubViewport.new();viewport.name="RulePlane_"+id
	viewport.size=Vector2i(2,2);viewport.disable_3d=true;viewport.world_2d=World2D.new()
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.gui_disable_input=true;viewport.handle_input_locally=false
	model_host.add_child(viewport)
	var world=Model.new();viewport.add_child(world)
	return world

func _build_room(desc: Dictionary) -> void:
	var id: String=desc.id
	var data: Dictionary=Chapter.level(id) if desc.has("chapter") else Levels.get_level(id).duplicate(true)
	if id!="l1" and desc.get("depth",6.5)==8:data.scene_size=Vector2(desc.width,desc.depth)
	if id=="l2":
		# The two old flat-map aisle bars were not part of the ledge/crate solution.
		# Reading furniture now defines these uses; the actual ledge is retained.
		for y in [3,9]:
			for x in range(5,17):data.rows[y][x]="."
		for x in range(25,30):data.rows[0][x]="."
	if id!="l2" and not desc.has("chapter"):
		for objective in data.get("objectives",[]):
			if objective.type=="reach":objective.text="抵达考核记录台"
	var column: float=9.5 if id=="l1" else Topology.entry_column(data)
	desc.entry_column=column;descriptors[id]=desc
	# Replace only the old south boundary opening, never interior puzzle geometry.
	var bottom: String="#".repeat(World.COLS)
	for x in range(int(column)-1,int(column)+2):bottom[x]="."
	data.rows[World.ROWS-1]=bottom
	if id == "d2":data.hints=["燃烧可以被冰冷抑制。尝试 muta ego in gelidus，或以铁质改变自身。", "利用已有物件施法，留意吟唱时机。"]
	var world=_new_model(id);world.build_model(data,player_model);models[id]=world
	if id!="l1":desc.entry_column=(column+.5)*world.scene_factor.x-.5
	# Imported 2D decoration colliders are presentation-only and must not become invisible walls.
	for child in world.obj_layer.get_children():
		if child.name == "Fixtures":_disable_colliders(child)
	for child in world.get_children():
		if child is Node2D and child != world.obj_layer and child != world.fx and not child is Camera2D and not child is StaticBody2D:_disable_colliders(child)
	var course=Course.new();course.name="Course_"+id;add_child(course);course.configure(id,world)
	course.feedback.connect(func(text):if current_id==id:ui.toast(text) if ui != null else null)
	course.completed.connect(_on_completed)
	course.player_lost.connect(_on_player_lost)
	course.spell_effect.connect(_spell_effect)
	states[id]=course
	if room_snapshots.has(id):
		Store.restore_room(world,room_snapshots[id]);course.finished=room_snapshots[id].get("finished",false)
		course.stats=Store._decode(room_snapshots[id].get("stats",{}))
		world.set_active(false)
	var view
	if ResourceLoader.exists("res://scenes/academy3d/"+id+".tscn") and not "--layout-export" in OS.get_cmdline_user_args() and not "--platform-review" in OS.get_cmdline_user_args():view=BakedView.new()
	else:view=SampleView.new() if id=="l1" else RoomView.new()
	view.name="Room_"+id;add_child(view)
	view.configure(desc,world,bank);views[id]=view
	world.set_active(false)

func _disable_colliders(node: Node) -> void:
	if node is CollisionObject2D:node.collision_layer=0;node.collision_mask=0
	if node is TileMapLayer:node.collision_enabled=false
	for child in node.get_children():_disable_colliders(child)

func _physics_process(delta: float) -> void:
	if not ready_to_play:return
	lock_cooldown=maxf(0,lock_cooldown-delta)
	if not scripted:
		var input:=Input.get_vector("game_left","game_right","game_up","game_down")
		var right:=Vector2(camera.global_basis.x.x,camera.global_basis.x.z).normalized()
		var back:=Vector2(camera.global_basis.z.x,camera.global_basis.z.z).normalized()
		player_model.move_input=Vector2.ZERO if overlay else right*input.x+back*input.y
	if overlay:player_model.move_input=Vector2.ZERO
	if not transitioning and player_model.chant.is_empty():_check_portals()
	if save_delay>=0:
		save_delay-=delta
		if save_delay<0:save_progress(false)

func _process(delta: float) -> void:
	if not ready_to_play:return
	_sync_player(delta)
	if not overlay and not scripted:_update_aim()
	_sync_mentor()
	for id in views:
		var view=views[id]
		var near: bool=view.position.distance_to(player_view.position)<30
		view.visible=near
		if near:view.sync();view.update_occlusion(camera,player_view.position,mentor_pos if mentor.visible and view.model.model_active else Vector3.INF)
	for id in sealed_doors:sealed_doors[id].visible=not Game.is_unlocked(id)
	for mesh in hall_occluders:
		var bounds: AABB=mesh.global_transform*mesh.get_aabb()
		mesh.visible=bounds.intersects_segment(camera.position,player_view.position+Vector3(0,.6,0))==null
	if not overlay:_update_preview()
	spell_visuals.update_preview(self)

func _room_in_view(view: Node3D) -> bool:
	if view.model==model:return true
	var minimum:=Vector2(INF,INF);var maximum:=Vector2(-INF,-INF)
	for x in [-.5,float(view.desc.width)+.5]:
		for z in [-.5,float(view.desc.depth)+.5]:
			for y in [0.0,4.0]:
				var point: Vector2=camera.unproject_position(view.position+Vector3(x,y,z))
				minimum=minimum.min(point);maximum=maximum.max(point)
	return Rect2(minimum,maximum-minimum).intersects(get_viewport().get_visible_rect().grow(96))

func _sync_mentor() -> void:
	if state != null:
		var teaching_spots: Dictionary={"l1":Vector3(3.55,0,2.3),"l2":Vector3(3.1,0,1.55),"l3":Vector3(3.1,0,1.55),"l4":Vector3(2.35,0,2.5),"l5":Vector3(2.0,0,2.6),"l6":Vector3(2.2,0,2.5),"l7":Vector3(1.3,0,4.0),"l8":Vector3(2.0,0,2.5),"l9":Vector3(1.6,0,4.0),"l10":Vector3(5.1,0,2.4),"l11":Vector3(3.2,0,2.4),"l12":Vector3(2.75,0,2.4)}
		mentor_pos=descriptors[current_id].origin+teaching_spots.get(current_id,Vector3(3.1,0,1.55))
	else:mentor_pos=Vector3(3,0,4.4)
	mentor.visible=mentor_pos.distance_to(player_view.position)<16 and (state==null or (state.lv.get("mode","")!="duel" and not state.lv.has("chapter")))
	mentor.position=mentor_pos

func _sync_player(delta: float, instant:=false) -> void:
	var origin:=Vector3.ZERO if state == null else Vector3(descriptors[current_id].origin)
	var p:=player_model.global_position/SCALE
	player_view.position=origin+Vector3(p.x,player_model.height/SCALE,p.y)
	var heading:=player_model.heading
	var facing:=1 if heading.x<0 else 2 if heading.x>0 else 3 if heading.y<0 else 0
	var action: String="cast" if not player_model.chant.is_empty() or player_model.cast_recovery>0 else "walk" if player_model.velocity.length()>3 else "idle"
	player_view.sprite.play(action+str(facing))
	player_view.sprite.modulate=Color(1,.6,.6) if player_model.hurt_flash>0 else Color(.7,.85,1) if player_model.has_q("gelidus") else Color.WHITE
	var target:=player_view.position+Vector3(0,.3,0)
	if state!=null:
		var d: Dictionary=descriptors[current_id]
		var center: Vector3=d.origin+Vector3(d.get("width",16.0)*.5,1.05,d.get("depth",6.5)*.5)
		var follow: Vector3=(player_view.position-center)*.12;follow.y=0
		target=center+follow.limit_length(.7)
		camera.size=lerpf(camera.size,maxf(11.0,(float(d.get("width",16.0))+3.0)*.5625),1.0 if instant else 1-exp(-delta*5))
	else:camera.size=lerpf(camera.size,10.5,1.0 if instant else 1-exp(-delta*5))
	var desired:=target+Vector3(sin(deg_to_rad(CAM_YAW))*12/tan(deg_to_rad(55)),12,cos(deg_to_rad(CAM_YAW))*12/tan(deg_to_rad(55)))
	camera.position=desired if instant else camera.position.lerp(desired,1-exp(-delta*7))

func _check_portals() -> void:
	if state == null:
		var point:=player_model.global_position/SCALE
		current_id="entrance" if point.y>3 else "hall"
		if point.x>18.6 and not scripted and not story_seen.has("c1_opening"):
			story_seen.c1_opening=true
			ui.announce(Chapter.TITLE)
			ui.show_dialogue("",Chapter.OPENING)
			return
		if descriptors.has("l2"):
			var north: Vector3=descriptors.l2.origin+Vector3(10.3125,0,0)
			if absf(point.x-north.x)<.61 and point.y<north.z and point.y>north.z-.32 and player_model.move_input.y>.1:
				if Game.is_done("l2"):request_enter("l2",false,true)
				elif lock_cooldown<=0:ui.toast("藏书门封印尚未解除 · 从南侧进入研习室");lock_cooldown=2
				return
		for id in descriptors:
			var desc: Dictionary=descriptors[id]
			var door_x: float=desc.origin.x+(desc.entry_column+.5)*.5
			if absf(point.x-door_x)<.61 and point.y>=desc.front and point.y<desc.front+.32 and player_model.move_input.y<-.1:
				if Game.is_unlocked(id):request_enter(id)
				elif lock_cooldown<=0:
					ui.toast("此研习室尚未开放 · 请先完成上一项课程");lock_cooldown=2
	else:
		if current_id=="l2" and state.finished and player_model.position.y<20 and absf(player_model.position.x-825)<50 and player_model.move_input.y<-.1:
			request_hall(true);return
		var x: float=(descriptors[current_id].entry_column+.5)*40
		if player_model.position.y>model.room_rect.end.y-20 and absf(player_model.position.x-x)<49 and player_model.move_input.y>.1:
			request_hall()

func request_enter(id: String, source_spawn:=false, north_entry:=false) -> bool:
	if not models.has(id) or not Game.is_unlocked(id) or transitioning or not player_model.chant.is_empty():return false
	transitioning=true
	var desc: Dictionary=descriptors[id]
	var point: Vector2=models[id].player_spawn if source_spawn else Vector2((desc.entry_column+.5)*40,models[id].room_rect.end.y-28)
	if north_entry:point=Vector2(825,32)
	call_deferred("_transfer",id,point,true)
	return true

func request_hall(north_exit:=false) -> void:
	if transitioning or not player_model.chant.is_empty():return
	transitioning=true
	var origin: Vector3=descriptors[current_id].origin
	var point: Vector2=Vector2(origin.x,origin.z)*SCALE+player_model.position
	if north_exit:point.y=minf(point.y,(origin.z-.15)*SCALE)
	else:point.y=maxf(point.y,(float(descriptors[current_id].front)+.23)*SCALE)
	call_deferred("_transfer","hall",point,true)

func _transfer(id: String, point: Vector2, autosave:=true) -> void:
	if state != null:
		room_snapshots[current_id]=Store.capture_room(model,state.stats,state.finished)
		state.active=false
		if state.ai:state.ai.active=false
	model.wizards.erase(player_model)
	model.set_active(false)
	model=hall if id in ["hall","entrance"] else models[id]
	state=states.get(id)
	current_id=id
	player_model.reparent(model.obj_layer)
	player_model.world=model
	player_model.position=point
	player_model.spawn_pos=point
	model.wizards.append(player_model)
	model.set_active(true)
	player_model.set_physics_process(true)
	if state != null:
		if id=="w0":state.lv.objectives[0].text="让磨坊的闸门打开" if known.has("fluens") else "调查磨坊 · 待学会流动之词后回访"
		state.active=true
		player_model.invincible=state.finished or (state.lv.get("mode","")!="duel" and not state.lv.get("danger",false))
		player_model.mana_regen=9 if state.lv.get("mode","")=="duel" else 30
		if state.ai:state.ai.active=not state.finished
		for word in state.lv.get("new_words",[]):known[word]=true
		if ui != null:ui.announce(state.lv.title,"课题已完成 · 机关状态保留" if state.finished else "决斗" if state.lv.get("mode","")=="duel" else Chapter.TITLE if state.lv.has("chapter") else Story.professor(state.lv) if state.lv.has("prof") else "")
	else:
		player_model.invincible=true;player_model.mana_regen=30
	transitioning=false
	_settle_player()
	if state != null and state.lv.has("chapter"):chapter.entered(id)
	if state != null and not scripted and not state.finished and Story.CHALLENGE.has(id) and not story_seen.has(id):
		story_seen[id]=true
		ui.show_dialogue(Story.CHALLENGE[id][0],Story.CHALLENGE[id][1])
	select_slot(slot_index)
	if autosave:save_delay=.6

var settle_token := 0
func _settle_player() -> void:
	# The physics server reads a kinematic body's jump between rule planes (or to a
	# loaded position) as one step of enormous velocity and hands it to any object it
	# contacts. Sit that single step out without a footprint.
	settle_token+=1
	var token:=settle_token
	var shapes:=player_model.find_children("*","CollisionShape2D",false,false)
	for shape in shapes:shape.disabled=true
	await get_tree().physics_frame
	await get_tree().physics_frame
	if token!=settle_token:return
	for shape in shapes:shape.disabled=false

func _unhandled_input(event: InputEvent) -> void:
	if not ready_to_play or scripted:return
	if Preferences.matches(event,"menu"):
		if overlay:ui.close_overlay()
		else:ui.open_menu()
		return
	if Preferences.matches(event,"research"):toggle_research(not overlay);return
	if overlay:return
	if Preferences.matches(event,"jump"):player_model.jump_buffer=.15
	elif Preferences.matches(event,"holster"):toggle_wand()
	elif Preferences.matches(event,"grimoire"):ui.toggle_grimoire()
	elif Preferences.matches(event,"interact"):interact()
	elif Preferences.matches(event,"hint"):show_hint()
	elif Preferences.matches(event,"cast"):
		if wand_drawn:cast_spell(equipped_spell,aim)
	else:
		var slot:=Preferences.slot_for(event)
		if slot>=0:select_slot(slot)

func select_slot(i: int) -> void:
	slot_index=clampi(i,0,3)
	equipped_spell=str(Game.save.slots[slot_index])
	equipped_parse=SpellParser.parse(equipped_spell,known,state.lv.get("ban",[]) if state != null else [])
	if ui != null:ui.refresh_slots()

func toggle_wand() -> void:
	wand_drawn=not wand_drawn
	ui.refresh_slots()
	save_delay=1

func cast_spell(text: String, point:=Vector2.INF) -> String:
	if overlay and not scripted:return "请先收起研究界面"
	if point==Vector2.INF:point=aim
	var parsed:=SpellParser.parse(text,known,state.lv.get("ban",[]) if state != null else [])
	var err: String=player_model.begin_cast(text,parsed,point)
	if not err.is_empty() and ui != null:ui.toast(err)
	return err

func _on_cast(wizard, text: String, plan: Dictionary) -> void:
	if state != null:state._on_player_cast(wizard,text,plan)
	else:Game.record_spell(text,plan.get("zh",text));_spell_effect(plan,wizard)

func _on_completed(id: String) -> void:
	if id=="l2" and models.l2.north_lock:models.l2.north_lock.set_deferred("disabled",true)
	save_delay=.5
	if ui != null:ui.refresh_slots()
	if not scripted and Story.AFTER.has(id):_after_course(id)
	if id in Chapter.ORDER:chapter.completed(id)

func _after_course(id: String) -> void:
	# Let the last spell land and the completion sound play before anyone speaks.
	await get_tree().create_timer(1.4).timeout
	if current_id!=id or overlay:return
	var duel: bool=states[id].lv.get("mode","")=="duel"
	var lines: Array=Story.AFTER[id].duplicate()
	if id=="d3":lines.append_array(Story.ENDING)
	ui.show_dialogue("" if duel else Story.professor(states[id].lv),lines)

func _on_player_lost() -> void:
	player_model.alive=true;player_model.hp=player_model.max_hp;player_model.mana=player_model.max_mana
	player_model.chant={};player_model.quals.clear();player_model.height=0;player_model.substance="caro"
	if state!=null and state.lv.has("chapter"):
		# In the waterworks nobody carries him out: he comes to just outside the door.
		var d: Dictionary=descriptors[current_id]
		ui.toast("洛恩在门外醒来 · 屋里的机关还是老样子")
		player_model.chant={}
		_transfer("hall",Vector2(d.origin.x+(d.entry_column+.5)*.5,float(d.front)+1.2)*SCALE,true)
		return
	ui.toast("教授把洛恩送回门廊休整 · 对手与机关状态保留")
	return_to_entrance()

func return_to_entrance() -> void:
	player_model.chant={}
	_transfer("entrance",Vector2(0,15*SCALE),true)

func set_overlay(value: bool) -> void:
	overlay=value
	player_model.move_input=Vector2.ZERO
	player_model.set_physics_process(not value)
	model.model_active=not value
	for obj in model.objects:
		obj.set_physics_process(not value)
		if value:obj.freeze=true
		else:obj._update_physics()
	if state != null:
		state.active=not value
		if state.ai:state.ai.active=not value and not state.finished
		if model.enemy:model.enemy.set_physics_process(not value)

func toggle_research(open: bool) -> void:ui.open_research(open)

func refresh_preview(text: String) -> void:
	var parsed:=SpellParser.parse(text,known,state.lv.get("ban",[]) if state != null else [])
	var p: Dictionary=Magic.plan(parsed.ast,model,player_model,aim) if parsed.get("ok",false) else {}
	ui.composer.set_plan_feedback(p.get("cost",0),p.get("msg",""),player_model.mana)

func _update_preview() -> void:
	var parsed: Dictionary=equipped_parse
	if not player_model.chant.is_empty():parsed=player_model.chant.parsed
	preview=Magic.plan(parsed.ast,model,player_model,aim) if wand_drawn and parsed.get("ok",false) else {}
	if not preview.is_empty():preview["advice"]=_preview_advice(preview)

func _preview_advice(plan: Dictionary) -> String:
	if not plan.get("ok",false):return ""
	var targets: Array=plan.get("targets",[])
	if targets.is_empty():return ""
	var preds: Array=plan.ast.get("preds",[])
	if plan.verb=="muta" and preds.size()==1 and preds[0].w=="gelidus" and targets.all(func(t):return not t.is_wizard and t.kind=="unda" and t.has_q("gelidus")):
		return "当前选中已冻结的水 · 用 non gelidus aqua，或指向下一格水"
	if plan.verb=="solve" and targets.any(func(t):return not t.is_wizard and t.kind=="unda" and t.base_quals.has("gelidus") and not t.has_q("gelidus")):
		return "解咒会恢复这道冰坝的初始冻结状态 · 融冰请用火或热源"
	return ""

func show_hint() -> void:
	if state == null:ui.toast("沿走廊进入开放的研习室；已完成的房间可随时回访。");return
	var hints: Array=state.lv.get("hints",[])
	if hints.is_empty():return
	ui.show_dialogue(Story.professor(state.lv),[hints[state.hint_i%hints.size()]])
	state.hint_i+=1

func interaction_prompt() -> String:
	if player_view==null:return ""
	if mentor.visible and player_view.position.distance_to(mentor_pos)<2.0:return "与导师交谈" if state == null else "与%s交谈"%Story.professor(state.lv)
	if state==null and player_view.position.distance_to(Vector3(10,0,7))<2:return "调查学院藏书目录"
	if state==null:
		var id:=nearby_portal()
		if not id.is_empty():return ("进入 · " if Game.is_unlocked(id) else "尚未开放 · ")+str(models[id].level.title)
	return ""

func nearby_portal() -> String:
	for id in descriptors:
		var d: Dictionary=descriptors[id]
		var point: Vector3=d.origin+Vector3((d.entry_column+.5)*.5,0,d.get("depth",6.5))
		if player_view.position.distance_to(point)<2.2:return id
	return ""

func interact() -> void:
	if interaction_prompt().is_empty():return
	if state == null:
		var portal:=nearby_portal()
		if not portal.is_empty():
			if Game.is_unlocked(portal):request_enter(portal)
			else:ui.toast("需先完成相邻的上一项研习 · 课程顺序见学院手札")
			return
		if player_view.position.distance_to(Vector3(10,0,7))<2:
			var titles: Array=[]
			for id in Levels.order():
				if Game.is_unlocked(id):titles.append(Levels.get_level(id).title)
			ui.show_dialogue("学院藏书目录",["可访问研习室："+"、".join(titles),"藏书厅保存已学词汇；实验室供自由尝试。门侧封印会随上一项研习完成而解除。"]);return
		ui.show_dialogue("学院导师",Story.HALL)
	elif state.finished:ui.show_dialogue(Story.professor(state.lv),Story.AFTER.get(current_id,["这门课题已经记在你名下了。"])+["机关会保持你离开时的样子。想再试别的解法，随时回来。"])
	else:
		var lines: Array=state.lv.get("intro",[])
		ui.show_dialogue(Story.professor(state.lv),Story.GREETING.get(current_id,[])+(lines if not lines.is_empty() else [state.lv.title]))

func save_progress(feedback:=true) -> void:
	if not ready_to_play:return
	if state!=null:room_snapshots[current_id]=Store.capture_room(model,state.stats,state.finished)
	var payload: Dictionary={"schema":3,"layout_version":"academy-rooms-v2","progress":Game.save,"learned":known,"rooms":room_snapshots,"player":Store.capture_wizard(player_model),"current":current_id,"slot":slot_index,"wand":wand_drawn,"story":story_seen}
	var error:=Store.save_file(save_path,payload)
	if feedback and ui!=null:ui.toast("学院进度已保存" if error==OK else "保存失败："+error_string(error))

func import_legacy(path: String) -> void:
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.has("done"):ui.toast("不是有效的旧版存档");return
	for key in ["done","seals","spells","slots","records"]:
		if data.has(key):Game.save[key]=data[key]
	for id in Levels.order():
		if Game.is_unlocked(id):known.merge(Game.known_words_for(id))
	for id in states:states[id].finished=Game.is_done(id)
	select_slot(slot_index);save_progress()

func _update_aim() -> void:
	if not player_model.chant.is_empty():aim=player_model.chant.hic;return
	var mouse:=get_viewport().get_mouse_position()
	var origin:=camera.project_ray_origin(mouse)
	var direction:=camera.project_ray_normal(mouse)
	var query:=PhysicsRayQueryParameters3D.create(origin,origin+direction*100,2)
	query.collide_with_areas=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.collider.has_meta("entity"):
		var entity=hit.collider.get_meta("entity")
		if is_instance_valid(entity):aim=entity.draw_bounds().get_center();return
	var intersection=Plane(Vector3.UP,0).intersects_ray(origin,direction)
	if intersection==null:return
	var room_origin:=Vector3.ZERO if state==null else Vector3(descriptors[current_id].origin)
	var local: Vector3=intersection-room_origin
	aim=Vector2(local.x,local.z)*SCALE
	var height: float=model.ground_height(aim)/SCALE
	if height>0:
		intersection=Plane(Vector3.UP,height).intersects_ray(origin,direction)
		if intersection!=null:local=intersection-room_origin;aim=Vector2(local.x,local.z)*SCALE

func _spell_effect(plan: Dictionary, caster: Wizard) -> void:
	if player_view==null:return
	SpellVisuals.emit_effect(self,plan,caster)

func _build_environment() -> void:
	var environment:=WorldEnvironment.new();var env:=Environment.new();environment.environment=env;add_child(environment)
	env.background_mode=Environment.BG_COLOR;env.background_color=Color(.07,.09,.14)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color(.50,.58,.86);env.ambient_light_energy=.34
	# Warm key against a cool, low fill; AgX keeps lamp highlights from clipping.
	env.tonemap_mode=Environment.TONE_MAPPER_AGX;env.tonemap_exposure=1.3
	# Contact shading so furniture and props sit on the floor.
	env.ssao_enabled=true;env.ssao_radius=1.0;env.ssao_intensity=1.4
	# Lamps and crystals bleed a little; nothing else blooms.
	env.glow_enabled=true;env.glow_intensity=.35;env.glow_hdr_threshold=1.05;env.glow_bloom=.04
	env.adjustment_enabled=true;env.adjustment_contrast=1.0;env.adjustment_saturation=1.10
	var sun:=DirectionalLight3D.new();add_child(sun);sun.rotation_degrees=Vector3(-52,-38,0)
	sun.light_color=Color(1,.80,.56);sun.light_energy=.62;sun.shadow_enabled=true;sun.directional_shadow_max_distance=30
	sun.shadow_blur=1.6;sun.directional_shadow_blend_splits=true

func _build_hall() -> void:
	hall_view=Node3D.new();hall_view.name="ConnectedArcades";add_child(hall_view)
	var regions:=_regions()
	preload("res://academy/corridor_paving.gd").build(hall_view,bank,regions)
	var entrance: Node3D=bank.instance("modules","Entrance");hall_view.add_child(entrance);entrance.position=Vector3(0,0,15)
	for mesh in entrance.find_children("*","MeshInstance3D",true,false):
		if str(mesh.name).contains("UpperOccluder"):hall_occluders.append(mesh)
	for desc in Topology.rooms(prototype):
		var frame: Node3D=bank.instance("modules","DoorFrame");hall_view.add_child(frame)
		var column: float=9.5 if desc.id=="l1" else (Topology.entry_column(Levels.get_level(desc.id))+.5)*(desc.width/16.0)-.5
		frame.position=desc.origin+Vector3((column+.5)*.5,0,desc.get("depth",6.5))
		if desc.id=="l1":frame.hide() # the sample already owns its true south doorway
		frame.scale.x=.83
		var seal: Node3D=bank.instance("props","Gate");hall_view.add_child(seal);seal.position=frame.position;seal.scale=Vector3(.9,1,.75);sealed_doors[desc.id]=seal
		var lamp:=OmniLight3D.new();hall_view.add_child(lamp);lamp.position=frame.position+Vector3(0,2,.7)
		lamp.light_color=Color(1,.63,.31);lamp.light_energy=1.3;lamp.omni_range=3;lamp.shadow_enabled=false
		if desc.id=="l2":
			var threshold: Vector3=desc.origin+Vector3(10.3125,0,0)
			hall.ramps.append({"rect":Rect2(Vector2(threshold.x-.9,threshold.z-1.5)*80,Vector2(1.8,1.5)*80),"height":43.0})
			if ResourceLoader.exists("res://assets/models/gallery_ramp.glb"):
				var ramp: Node3D=load("res://assets/models/gallery_ramp.glb").instantiate();hall_view.add_child(ramp);ramp.position=threshold
	var reading: Node3D=bank.instance("furniture","Desk_Study_A");hall_view.add_child(reading);reading.position=Vector3(10,0,7)
	var library: Node3D=bank.instance("furniture","Library_West_North");hall_view.add_child(library);library.position=Vector3(15,0,5)
	# Repeated architectural bays, with genuine openings where cross corridors meet.
	var rows:=2 if prototype else 8
	for row in rows:
		var front: float=-11.0*row
		for x in [-16.0,-12.0,-8.0,-4.0,4.0,8.0,12.0,16.0]:
			if row==0 and x<0:continue # archive experiment annex supplies this wall
			_hall_wall("SouthWall4",Vector3(x,0,front+3),0,Vector3.ONE)
		if row>0:
			for x in [-2.0,2.0]:_hall_wall("FullWall2",Vector3(x,0,front+3.75),PI/2,Vector3(.75,1,1))
	# The entrance hall has its own boundary, not paving fading into the void.
	for z in [5.0,9.0]:_hall_wall("FullWall4",Vector3(18,0,z),PI/2,Vector3.ONE)
	for x in [2.0,6.0,10.0,14.0]:_hall_wall("SouthWall4",Vector3(x,0,13),0,Vector3.ONE)
	for z in [5.5,8.5]:
		var desk: Node3D=bank.instance("furniture","Desk_Study_B");hall_view.add_child(desk);desk.position=Vector3(12.5,0,z)
		var chair: Node3D=bank.instance("furniture","Desk_Study_B_chair");hall_view.add_child(chair);chair.position=Vector3(12.5,0,z+1)
	for x in [6.0,10.0,14.0]:
		var shelf: Node3D=bank.instance("furniture","Library_West_North");hall_view.add_child(shelf);shelf.position=Vector3(x,0,3.4);shelf.rotation.y=-PI/2
	var focus: Node3D=bank.instance("props","Crystal");hall_view.add_child(focus);focus.position=Vector3(6,0,8);focus.scale=Vector3.ONE*1.5
	var focus_light:=OmniLight3D.new();focus.add_child(focus_light);focus_light.position.y=1.3;focus_light.light_color=Color(.3,.8,.85);focus_light.light_energy=3;focus_light.omni_range=5

	preload("res://academy/duel_room_decor.gd").decorate_hall(hall_view,bank)
	preload("res://academy/grounds.gd").build(self,hall_view,prototype)

	# Public furniture has real ground footprints; the four-metre spine stays open.
	for z in [5.5,8.5]:
		_hall_footprint(Vector2(12.5,z),Vector2(1.5,.8))
		_hall_footprint(Vector2(12.5,z+1),Vector2(.52,.53))
		_hall_footprint(Vector2(11.5,z),Vector2(.4,.4))
	for x in [6.0,10.0,14.0]:_hall_footprint(Vector2(x,3.4),Vector2(1.91,.66))
	_hall_footprint(Vector2(15,5),Vector2(.66,1.91))
	_hall_footprint(Vector2(10,7),Vector2(1.5,.8))
	_hall_footprint(Vector2(6,8),Vector2(1.1,1.1))
	_hall_footprint(Vector2(3.1,11),Vector2(1.3,.45))
	for x in [7.0,10.0]:_hall_footprint(Vector2(x,11.9),Vector2(2.1,.5))
	_hall_footprint(Vector2(16.7,11.7),Vector2(.6,.6))

func _hall_footprint(point: Vector2, size_: Vector2) -> void:
	var body:=StaticBody2D.new();hall.obj_layer.add_child(body);body.collision_layer=1
	hall._add_rect(body,Rect2((point-size_/2)*80,size_*80))

func _hall_wall(module: String, point: Vector3, angle: float, size_: Vector3) -> void:
	var part: Node3D=bank.instance("modules",module);hall_view.add_child(part);part.position=point;part.rotation.y=angle;part.scale=size_
	for mesh in part.find_children("*","MeshInstance3D",true,false):hall_occluders.append(mesh)

func _keep_role(node: Node, role: String) -> void:
	for child in node.find_children("*","MeshInstance3D",true,false):
		if not str(child.name).contains("_"+role+"_"):child.queue_free()

func _exit_tree() -> void:
	spell_visuals.dispose()
	var waterworks=load("res://academy/waterworks_view.gd")
	waterworks.dispose()
	RoomView.receded_materials.clear()
	if bank:bank.dispose()


