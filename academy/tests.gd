extends Node
## Live physics acceptance: no objective flags, enemy HP or puzzle state are fabricated.
## The separate access group temporarily unlocks doors only, never states.finished.
var academy
var failures:=0
var checks:=[]
var original_player_id:=0
var courses: Array=[]

func run(root) -> void:
	academy=root;seed(3314)
	courses=JSON.parse_string(FileAccess.get_file_as_string("res://../../reports/academy/course_manifest.json")).courses
	original_player_id=academy.player_model.get_instance_id()
	await frames(8)
	if "--dev-baseline-test" in OS.get_cmdline_user_args():
		check(Levels.order().all(func(id):return Game.is_done(id) and academy.states[id].finished),"development snapshot restores all prologue controllers and progress consistently")
		check(academy.models.l1.objects.any(func(o):return o.kind=="liber" and academy.models.l1.zones.Z.has_point(o.position)),"development snapshot restores the truly returned book")
		check(not academy.models.l9.objects.any(func(o):return o.alive and o.kind=="funis"),"development snapshot retains the burnt rope rather than an unsolved room")
		check(academy.models.l9.gates[0].open>.7,"development snapshot retains open puzzle gate")
		check(academy.models.l2.north_lock.disabled,"development snapshot opens the actual north exit")
		check(academy.known.has("muta") and academy.known.has("solve"),"development snapshot keeps learned prologue words")
		check(academy.save_path.contains("dev-baseline-save"),"development baseline test never writes player or normal development saves")
		finish();return

	if "--access-only" in OS.get_cmdline_user_args():
		await access_checks()
		finish();return
	if "--restore-test" in OS.get_cmdline_user_args():
		check(Game.is_done("l1"),"fresh process retains first course completion")
		check(academy.known.has("liber"),"fresh process retains learned vocabulary")
		check(Game.save.slots[0]=="trahe liber ad hic","fresh process retains four-slot equipment")
		check(not academy.wand_drawn,"fresh process retains holstered wand")
		for object in academy.models.l1.objects:
			if object.kind=="liber":print("RESTORE BOOK actual=",object.global_position," zone=",academy.models.l1.zones.Z," frozen=",object.freeze," active=",academy.models.l1.model_active)
		check(academy.models.l1.objects.any(func(o):return o.kind=="liber" and academy.models.l1.zones.Z.has_point(o.global_position)),"fresh process restores returned book position")
		finish();return
	check(not academy.request_enter("l2"),"room 2 initially locked")
	# Actual walk from porch through entrance and shared hall, then across door trigger.
	await walk(Vector2(0,120),false,1400)
	var l1_x: float=(academy.descriptors.l1.origin.x+(academy.descriptors.l1.entry_column+.5)*.5)*80
	await walk(Vector2(l1_x,120),false,1000)
	await walk(Vector2(l1_x,0),false,400,"l1")
	check(academy.current_id=="l1","walk from entrance enters archive without scene restart")
	if academy.current_id!="l1":finish();return
	await walk(academy.models.l1.player_spawn,false)
	await run_course("l1")
	var book_before:=Vector2.ZERO
	for o in academy.model.objects:
		if o.kind=="liber":book_before=o.global_position
	Game.save.slots=["trahe liber ad hic","leva liber","leva hic",""]
	academy.select_slot(0)
	academy.toggle_research(true)
	check(academy.overlay and academy.ui.composer.visible,"research opens with original language editor")
	academy.ui.composer.set_text("trahe liber ad hic")
	academy.toggle_research(false)
	check(not academy.overlay,"research returns to exploration")
	await frames(2)
	await ui_checks()
	await leave_room()
	check(academy.state==null,"archive exit returns to shared corridor")
	var l2_x: float=(academy.descriptors.l2.origin.x+(academy.descriptors.l2.entry_column+.5)*.5)*80
	await walk(Vector2(l2_x,120),false,1000)
	await walk(Vector2(l2_x,0),false,400,"l2")
	check(academy.current_id=="l2","walk across hall enters second room")
	if academy.current_id=="l2":
		await walk(academy.model.player_spawn,false)
		await run_course("l2")
		await leave_north()
		var north: Vector3=academy.descriptors.l2.origin+Vector3(10.3125,0,0)
		await walk(Vector2(north.x,north.z-.8)*80,false)
		await walk(Vector2(north.x,north.z)*80,false,400,"l2")
		check(academy.current_id=="l2" and academy.state.finished,"north gallery ramp permits revisiting completed room")
		await leave_north()
	# Navigate central spine to next wing rather than loading another level.
	await walk(Vector2(0,-760),false,1000)
	var d: Dictionary=academy.descriptors.l3
	var door_x: float=(d.origin.x+(d.entry_column+.5)*.5)*80
	await walk(Vector2(door_x,-760),false,1000)
	await walk(Vector2(door_x,-880),false,400,"l3")
	check(academy.current_id=="l3","walk along spine reaches third room")
	if academy.current_id=="l3":
		await walk(academy.model.player_spawn,false)
		await run_course("l3")
		await leave_room()
	check(academy.player_model.get_instance_id()==original_player_id,"one persistent player across first three rooms")
	check(academy.models.l1.objects.any(func(o):return o.kind=="liber" and o.global_position.distance_to(book_before)<2),"inactive archive retains solved book state")
	if not academy.prototype:
		for id in Levels.order().slice(3):
			academy.request_enter(id,true)
			await frames(8)
			check(academy.current_id==id,"unlocked sequence enters "+id)
			if academy.current_id!=id:continue
			if id.begins_with("d"):await duel(id)
			else:await run_course(id)
			if academy.state!=null:academy.request_hall();await frames(8)
		var alternates: Array=await preload("res://academy/alternate_tests.gd").run(academy)
		for result in alternates:check(result.pass,result.check)
		await access_checks()
	# Revisit via same resident instance, save original record, then return to entry.
	academy.request_enter("l1",true);await frames(8)
	check(academy.states.l1.finished,"returning to completed archive retains completion")
	check(academy.known.has("omnis"),"revisiting first room does not forget learned words")
	academy.wand_drawn=false
	academy.save_progress(false)
	check(FileAccess.file_exists(academy.save_path),"versioned independent save written")
	finish()

func ui_checks() -> void:
	var ui=academy.ui
	var hud=ui.hud
	check(hud.medallions[0].seal.spell=="trahe liber ad hic" and hud.medallions[3].seal.spell.is_empty(),"memory slots show one composed seal per spell and none when empty")
	check(hud.medallions[0].tooltip_text.begins_with("trahe liber ad hic"),"seal hover keeps the original phrase")
	hud.medallions[1].pressed.emit()
	check(academy.slot_index==1 and hud.medallions[1].active,"clicking a seal selects that slot")
	academy.select_slot(0)
	hud.wand_button.pressed.emit()
	check(not academy.wand_drawn and hud.medallions[0].dimmed,"empty hand dims the seals")
	hud.wand_button.pressed.emit()
	check(academy.wand_drawn and hud.medallions[0].active and not hud.medallions[0].dimmed,"drawing the wand restores the selected seal")
	check(hud.objective_marks.size()==academy.state.lv.objectives.size() and hud.optional_marks.is_empty() and hud.optional_toggle!=null,"tracker lists objectives with optional seals folded")
	hud.optional_toggle.pressed.emit()
	await frames(2)
	check(hud.optional_marks.size()==academy.state.lv.seals.size(),"optional seals unfold in place")
	hud.optional_toggle.pressed.emit()
	await frames(2)
	ui.toast("测试提示")
	academy.toggle_research(true)
	await frames(2)
	check(not hud.chrome.visible and hud.toast_pill.visible,"overlays hide world HUD but keep messages")
	var composer=ui.composer
	var anchors:=[composer.delete_button.position,composer.clear_button.position,composer.remember_button.position]
	composer.set_text("muta omnis non ferrum sphaera prope hic in gelidus et gravis")
	await frames(2)
	check(anchors==[composer.delete_button.position,composer.clear_button.position,composer.remember_button.position],"delete, clear and remember stay put for a long spell")
	check(composer.tokens.get_child_count()==composer.parsed.tokens.size(),"every written word is read back with its role")
	var shelves:=0
	for group in ui.Kit.POS_GROUPS:
		if Lex.WORDS.keys().any(func(word):return academy.known.has(word) and Lex.WORDS[word].pos in group[1]):shelves+=1
	check(composer.shelves.get_child_count()==shelves,"vocabulary sits on one shelf per part of speech")
	composer.set_text("leva liber")
	composer.select_slot(3)
	composer.remember_button.pressed.emit()
	check(Game.save.slots[3]=="leva liber" and academy.slot_index==3,"remembering writes the chosen seal and equips it")
	composer.delete_button.pressed.emit()
	check(composer.get_text()=="leva","delete removes the last word")
	composer.clear_button.pressed.emit()
	check(composer.get_text().is_empty(),"clear empties the line")
	composer.load_slot(0)
	check(composer.get_text()=="trahe liber ad hic","a seal can be taken out for rewriting")
	Game.save.slots[3]=""
	academy.select_slot(0)
	academy.toggle_research(false)
	for kind in ["grimoire","menu","map","settings","archive"]:
		match kind:
			"grimoire":ui.toggle_grimoire()
			"menu":ui.open_menu()
			"map":ui.open_map()
			"settings":ui.open_settings()
			"archive":ui.open_archive()
		await frames(2)
		check(ui.overlay_kind==kind and academy.overlay,"screen opens: "+kind)
		ui.close_overlay()
		check(ui.overlay_kind.is_empty() and not academy.overlay,"screen closes: "+kind)
	ui.show_dialogue("课程导师",["第一句。","第二句。"])
	check(ui.overlay_kind=="dialogue" and ui.dialogue_page.text=="1 / 2","mentor dialogue opens on its first line")
	ui._advance_dialogue();ui._advance_dialogue()
	check(ui.dialogue_page.text=="2 / 2","first press completes the line, second turns the page")
	ui._advance_dialogue();ui._advance_dialogue()
	check(ui.overlay_kind.is_empty() and not academy.overlay,"dialogue ends back in exploration")
	var story=academy.Story
	var spoken:=0
	for id in story.GREETING:
		var level: Dictionary=Levels.get_level(id)
		ui.show_dialogue(story.professor(level),story.GREETING[id]+level.get("intro",[]));spoken+=int(ui.overlay_kind=="dialogue");ui.close_overlay()
	for id in story.AFTER:
		ui.show_dialogue("",story.AFTER[id]+(story.ENDING if id=="d3" else []));spoken+=int(ui.overlay_kind=="dialogue");ui.close_overlay()
	for id in story.CHALLENGE:
		ui.show_dialogue(story.CHALLENGE[id][0],story.CHALLENGE[id][1]);spoken+=int(ui.overlay_kind=="dialogue");ui.close_overlay()
	ui.show_dialogue("",story.OPENING);spoken+=int(ui.overlay_kind=="dialogue");ui.close_overlay()
	check(spoken==story.GREETING.size()+story.AFTER.size()+story.CHALLENGE.size()+1 and Levels.order().all(func(id):return story.GREETING.has(id) or story.CHALLENGE.has(id)) and Levels.order().all(func(id):return story.AFTER.has(id)),"every course and duel has prologue lines that open as dialogue")
	academy.show_hint()
	check(ui.overlay_kind=="dialogue","course hint is spoken by the professor");ui.close_overlay()
	await frames(2)
	check(hud.chrome.visible,"world HUD returns after overlays")

func run_course(id: String) -> void:
	var data: Dictionary={}
	for entry in courses:
		if entry.id==id:data=entry;break
	print("COURSE START ",id," player=",academy.player_model.position)
	if id=="l1":
		await cast("trahe liber ad hic",academy.model.zones.Z.get_center())
		await frames(310)
		check(academy.states[id].finished,"original book return objective in approved sample layout")
		return
	for step in data.get("reference_sim_steps",[]):
		if academy.states[id].finished:break
		match step[0]:
			"cast":await cast(step[1],reference_hic(step[1],Vector2(step[2][0],step[2][1])))
			"wait":await frames(ceili(float(step[1])*60))
			"walk":await walk(Vector2(step[1][0],step[1][1])*academy.model.scene_factor,false)
			"jump":await walk(Vector2(step[1][0],step[1][1])*academy.model.scene_factor,true,120)
	if id=="l2" and not academy.state.finished:await walk(academy.model.door.get_center(),false)
	await frames(65)
	check(academy.states[id].finished,"original objectives completed "+id)
	if not academy.states[id].finished:
		print("FAIL DETAIL pos=",academy.player_model.position," height=",academy.player_model.height," objectives=",academy.states[id].lv.objectives)
		for ob in academy.model.objects:print("OBJECT ",ob.kind," ",ob.position," h=",ob.height," glide=",ob.glide_time," vel=",ob.linear_velocity," path=",ob.path)

func cast(text: String, point: Vector2) -> void:
	var error: String=academy.cast_spell(text,point)
	check(error.is_empty(),"cast accepted: "+text+(" / "+error if not error.is_empty() else ""))
	if not error.is_empty():return
	var parsed:=SpellParser.parse(text,academy.known)
	await frames(ceili(academy.player_model.chant_time(parsed)*60)+8)

func reference_hic(text: String, original_point: Vector2) -> Vector2:
	var factor: Vector2=academy.model.scene_factor
	var mapped:=original_point*factor
	if not "hic" in text.split(" "):return mapped
	# Original reference points may target elevated bodies: planar coordinates scale,
	# height and authored object extents do not. Reconstruct each original draw box
	# using its current unscaled offset/height, identify the original intended entity,
	# then aim at that exact resident entity's actual current draw box.
	var target=null
	var nearest:=INF
	for object in academy.model.objects:
		if not is_instance_valid(object) or not object.alive:continue
		var actual: Rect2=object.draw_bounds()
		var original:=Rect2(object.global_position/factor+(actual.position-object.global_position),actual.size).grow(5)
		if original.has_point(original_point):
			var distance: float=original.get_center().distance_squared_to(original_point)
			if distance<nearest:nearest=distance;target=object
	if target!=null:
		mapped=target.draw_bounds().get_center()
		print("REFERENCE HIC ",academy.current_id," original=",original_point," target=",target.kind," height=",target.height," actual=",mapped)
	return mapped

func frames(count: int) -> void:
	for i in count:await get_tree().physics_frame

func walk(goal: Vector2, jump: bool, budget:=650, stop_room:="") -> void:
	var wizard: Wizard=academy.player_model
	if jump:wizard.jump_buffer=.15
	for frame in budget:
		if not stop_room.is_empty() and academy.current_id==stop_room:break
		if wizard.position.distance_to(goal)<7:break
		if academy.state!=null and academy.state.finished and stop_room.is_empty() and not leaving:break
		wizard.move_input=(goal-wizard.position).normalized()
		await get_tree().physics_frame
	wizard.move_input=Vector2.ZERO
	await frames(3)

var leaving:=false
func leave_north() -> void:
	leaving=true
	await frames(280)
	await walk(Vector2(825,-20),false,450,"hall")
	check(academy.state==null,"north book door joins next public gallery")
	leaving=false

func leave_room() -> void:
	leaving=true
	var id: String=academy.current_id
	var x: float=(academy.descriptors[id].entry_column+.5)*40
	# Clear any active levitation by letting it end, not mutating its duration.
	await frames(360)
	var height: float=academy.model.room_rect.end.y
	await walk(Vector2(academy.player_model.position.x,height-80),false,1000)
	await walk(Vector2(x,height-80),false,1000)
	await walk(Vector2(x,height+15),false,400,"hall")
	check(academy.state==null,"physical south doorway exit "+id)
	leaving=false

func duel(id: String) -> void:
	var enemy: Wizard=academy.model.enemy
	var before_hp: float=enemy.hp
	var bot=load("res://academy/test_duelist.gd").new()
	add_child(bot);bot.me=academy.player_model;bot.foe=enemy;bot.world=academy.model
	bot.tier=academy.state.lv.get("ai_tier",1);bot.vocabulary=academy.known;bot.active=true
	var defeats:=0
	for frame in 18000:
		if academy.states[id].finished:break
		if academy.current_id!=id:
			bot.active=false
			if not academy.transitioning and academy.player_model.chant.is_empty():
				academy.request_enter(id,true);defeats+=1
		else:bot.active=true
		await get_tree().physics_frame
	bot.active=false
	academy.player_model.move_input=Vector2.ZERO
	await frames(40)
	print("DUEL DETAIL ",id," casts=",bot.accepted," enemyhp=",enemy.hp," defeats=",defeats)
	check(bot.accepted>0 and enemy.hp<before_hp,"player spells cause real duel damage "+id)
	check(academy.states[id].finished,"duel victory with original rules "+id)
	bot.queue_free()

func check(ok: bool, label: String) -> void:
	checks.append({"pass":ok,"check":label})
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)

func access_checks() -> void:
	var results: Array=await preload("res://academy/access_tests.gd").run(academy)
	for result in results:check(result.pass,result.check)

func finish() -> void:
	var name_: String="dev-baseline" if "--dev-baseline-test" in OS.get_cmdline_user_args() else "access" if "--access-only" in OS.get_cmdline_user_args() else "restore" if "--restore-test" in OS.get_cmdline_user_args() else "prototype" if academy.prototype else "full"
	var file:=FileAccess.open("res://../../reports/academy/"+name_+"-results.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"failures":failures,"checks":checks},"  "))
	print("ACADEMY TEST DONE ",name_," failures=",failures)
	get_tree().quit(1 if failures else 0)
