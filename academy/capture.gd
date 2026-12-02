extends Node
var academy
func run(root) -> void:
	academy=root
	await frames(45)
	if "--issues-review" in OS.get_cmdline_user_args():
		await preload("res://academy/issue_visual_review.gd").new().run(root);return
	if "--platform-review" in OS.get_cmdline_user_args():
		await platform_review();return
	if "--overview" in OS.get_cmdline_user_args():
		await overview();return
	if "--chapter1" in OS.get_cmdline_user_args():
		await chapter_shots();return
	await shot("entrance",Vector2(0,13.5*80))
	await shot("hall",Vector2(-4*80,1.5*80))
	academy.ui.open_map();await shot("academy-map",academy.player_model.position);academy.ui.close_overlay()
	for id in (["l1","l2","l3"] if academy.prototype else ["l1","l2","l3","l4","l5","l6","l7","l8","l9","l10","l11","l12","d1","d2","d3","lab"]):
		if not academy.models.has(id):continue
		# Capture preparation only: not counted as completion or gameplay evidence.
		for previous in Levels.order():
			if previous==id:break
			Game.save.done[previous]=true
		academy.request_enter(id,true)
		await frames(8)
		if academy.state.ai:academy.state.ai.active=false
		academy.player_model.move_input=Vector2.ZERO
		# Capture uses empty hands outside L1, avoiding a stale L1 book-spell failure.
		if id!="l1" and academy.wand_drawn:academy.toggle_wand()
		await shot(id,academy.player_model.position)
		if id=="l1":
			academy.aim=academy.model.zones.Z.get_center()
			Game.save.slots=["trahe liber ad hic","leva liber","leva hic",""]
			academy.select_slot(0)
			academy.cast_spell("trahe liber ad hic",academy.aim)
			await frames(50)
			await shot("l1-cast",academy.player_model.position)
			academy.ui.hud.optional_toggle.pressed.emit()
			Game.save.slots[3]="muta omnis non ferrum sphaera prope hic in gelidus et gravis"
			await shot("l1-optional-long",academy.player_model.position)
			academy.ui.hud.optional_toggle.pressed.emit();Game.save.slots[3]=""
			academy.toggle_research(true);await frames(5)
			await shot("research-empty",academy.player_model.position)
			academy.ui.composer.set_text("trahe liber ad hic")
			await shot("research",academy.player_model.position)
			academy.known=Game.known_words_for("l12")
			academy.ui.open_research(true)
			academy.ui.composer.set_text("muta omnis non ferrum sphaera prope hic in gelidus et")
			await shot("research-full",academy.player_model.position)
			academy.known=Game.known_words_for("l1")
			academy.ui.close_overlay()
			academy.ui.show_dialogue("课程导师",academy.state.lv.get("intro",["……"]))
			academy.ui._advance_dialogue()
			await shot("dialogue",academy.player_model.position)
			academy.ui.show_dialogue("学院藏书目录",["可访问研习室：第一句咒语、高处的门","藏书厅保存已学词汇；实验室供自由尝试。"])
			academy.ui._advance_dialogue()
			await shot("notice",academy.player_model.position)
			academy.ui.open_menu();await shot("menu",academy.player_model.position)
			academy.ui.open_settings();await shot("settings-audio",academy.player_model.position)
			academy.ui.modal.get_child(0).select(1);await shot("settings-keys",academy.player_model.position)
			academy.ui.open_archive();await shot("archive",academy.player_model.position)
			academy.known=Game.known_words_for("l7")
			academy.ui.toggle_grimoire();await shot("grimoire-words",academy.player_model.position)
			academy.ui.grimoire.select(1);await shot("grimoire-grammar",academy.player_model.position)
			academy.ui.grimoire.select(3);await shot("grimoire-journal",academy.player_model.position)
			academy.known=Game.known_words_for("l1")
			academy.ui.close_overlay()
			academy.player_model.hp=47;academy.player_model.mana=38
			await shot("l1-hurt",academy.player_model.position)
			academy.player_model.hp=100;academy.player_model.mana=100
		academy.request_hall();await frames(5)
	print("CAPTURE DONE")
	get_tree().quit()

func frames(count: int) -> void:
	for i in count:await get_tree().physics_frame

func platform_review() -> void:
	academy.known=Game.known_words_for("l2")
	Game.save.done["l1"]=true
	academy._transfer("l2",academy.models.l2.player_spawn,false)
	Game.save.slots=["leva ego","trahe arca ad hic","leva arca",""]
	academy.select_slot(0)
	await frames(12)
	var suffix: String="before" if "--platform-baseline" in OS.get_cmdline_user_args() else "shape" if "--platform-shape" in OS.get_cmdline_user_args() else "after"
	await shot("l2-platform-"+suffix,academy.player_model.position)
	if suffix!="after":get_tree().quit();return
	if "--platform-box" in OS.get_cmdline_user_args():
		var steps: Array=[["cast","trahe arca ad hic",Vector2(857,263)],["wait",1.8],["walk",Vector2(521,310)],["walk",Vector2(811,264)],["jump",Vector2(856,263)],["wait",.32],["jump",Vector2(927,263)],["walk",Vector2(1100,260)]]
		for step in steps:
			match step[0]:
				"cast":academy.cast_spell(step[1],step[2]*academy.model.scene_factor);await frames(90)
				"wait":await frames(ceili(step[1]*60))
				"walk","jump":await move_to(step[1]*academy.model.scene_factor,step[0]=="jump")
			print("PLATFORM_STEP ",step," position=",academy.player_model.position," height=",academy.player_model.height)
		await move_to(academy.model.door.get_center(),false)
		await frames(60)
		await shot("l2-box-upper",academy.player_model.position)
	else:
		await move_to(Vector2(500,310)*academy.model.scene_factor,false)
		await move_to(Vector2(843,310)*academy.model.scene_factor,false)
		academy.cast_spell("leva ego",Vector2.ZERO);await frames(40)
		await move_to(Vector2(1100,260)*academy.model.scene_factor,false)
		await move_to(academy.model.door.get_center(),false)
		await frames(180)
		await shot("l2-levitation-upper",academy.player_model.position)
	print("PLATFORM_INTERACTION complete=",academy.state.finished," height=",academy.player_model.height)
	get_tree().quit()

func chapter_shots() -> void:
	# Capture preparation only: doors are opened by fixture, nothing is solved.
	await shot("c1-passage",Vector2(22,1.5)*80)
	await shot("c1-hub",Vector2(44,1.5)*80)
	await shot("c1-bridge-up",Vector2(44,-12.5)*80)
	for id in academy.chapter.ORDER:
		for other in academy.chapter.ORDER:Game.save.done[other]=true
		Game.save.done.erase(id)
		academy.request_enter(id,true)
		await frames(10)
		academy.player_model.move_input=Vector2.ZERO
		if id=="w7":academy.player_model.invincible=true
		await shot("c1-"+id,academy.player_model.position)
		if id=="w1":
			for x in range(13,16):academy.cast_spell("muta hic in gelidus",Vector2(x+.5,7.5)*40);await frames(50)
			academy.player_model.position=Vector2(14.5,7.5)*40
			await shot("c1-w1-ice",academy.player_model.position)
		if id=="w2":
			academy.cast_spell("muta omnis gelidus in ardens",Vector2.ZERO);await frames(80)
			await shot("c1-w2-flow",academy.player_model.position)
		if id=="w4":
			academy.player_model.position=Vector2(11.5,6.5)*40
			academy.cast_spell("muta funis in ardens",Vector2.ZERO);await frames(170)
			await shot("c1-w4-down",academy.player_model.position)
		if id=="w7":
			academy.cast_spell("muta hic in gelidus",Vector2(10.5,2.5)*40);await frames(60)
			await shot("c1-w7-stalled",academy.player_model.position)
		academy.request_hall();await frames(6)
	academy.ui.open_map();await shot("c1-map",academy.player_model.position);academy.ui.close_overlay()
	print("CAPTURE DONE")
	get_tree().quit()

func overview() -> void:
	# Plan views of the whole academy for layout review; not gameplay evidence.
	academy.set_process(false)
	academy.ui.hide()
	for id in academy.views:
		academy.views[id].visible=true;academy.views[id].sync()
		for mesh in academy.views[id].wall_meshes:mesh.visible=true
	for mesh in academy.hall_occluders:mesh.visible=true
	var camera: Camera3D=academy.camera
	camera.far=400
	for view in [["overview",Vector3(-90,0,0),Vector3(0,150,-34),112.0],["overview-south",Vector3(-90,0,0),Vector3(0,150,-2),44.0],["overview-mid",Vector3(-90,0,0),Vector3(0,150,-38),44.0],["overview-north",Vector3(-90,0,0),Vector3(0,150,-72),44.0],["overview-oblique",Vector3(-40,-25,0),Vector3(-45,95,75),120.0]]:
		camera.rotation_degrees=view[1];camera.position=view[2];camera.size=view[3]
		await frames(6)
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("res://../../reports/academy/screenshots/"+view[0]+".png")
		print("SCREENSHOT ",view[0])
	get_tree().quit()

func move_to(point: Vector2, jump: bool) -> void:
	if jump:academy.player_model.jump_buffer=.15
	for i in (120 if jump else 480):
		if academy.player_model.position.distance_to(point)<7:break
		academy.player_model.move_input=(point-academy.player_model.position).normalized()
		await get_tree().physics_frame
	academy.player_model.move_input=Vector2.ZERO
	print("MOVE_TO ",point," reached=",academy.player_model.position," height=",academy.player_model.height)

func shot(label: String, point: Vector2) -> void:
	academy.player_model.position=point
	academy.player_model.velocity=Vector2.ZERO
	academy._sync_player(1,true)
	await frames(15)
	RenderingServer.force_draw(false)
	var image:=get_viewport().get_texture().get_image()
	var path: String="res://../../reports/academy/screenshots/"+label+".png"
	image.save_png(path)
	print("SCREENSHOT ",label," ",image.get_size())
