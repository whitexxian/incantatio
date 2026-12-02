extends RefCounted
## Hidden Forward+ evidence: bounded visual checks and forced draw cost, not human play.
const OUT="res://../../reports/academy/issues-20261201/"
var academy
var tree: SceneTree
func frames(n: int) -> void:
	for i in n:await tree.physics_frame
func shot(name_: String) -> void:
	RenderingServer.force_draw(false)
	academy.get_viewport().get_texture().get_image().save_png(OUT+name_+".png")
func run(root) -> void:
	academy=root;tree=root.get_tree()
	var metrics: Array=[]
	for id in Levels.order():Game.save.done[id]=true
	for id in preload("res://academy/chapter1.gd").ORDER:Game.save.done[id]=true
	academy.known=Game.known_words_for("d3")
	for word in ["aqua","rota","funis","fluens"]:academy.known[word]=true
	academy.wand_drawn=false
	Game.save.slots=["trahe liber ad hic","muta aqua in gelidus","iace sphaera ad hic","solve hic"]
	for id in (["w1","w7"] if "--font-check" in OS.get_cmdline_user_args() else ["l1","l5","l10","w1","w7"]):
		academy._transfer(id,academy.models[id].player_spawn,false)
		if academy.state.ai:academy.state.ai.active=false
		academy.player_model.invincible=true
		await frames(280)
		academy._sync_player(1,true);await frames(2);shot(id+"-idle")
		var times: Array=[]
		for i in 24:
			await frames(1)
			var began:=Time.get_ticks_usec()
			RenderingServer.force_draw(false)
			var pixels=academy.get_viewport().get_texture().get_image()
			times.append((Time.get_ticks_usec()-began)/1000.0)
			if i==0:pixels.save_png(OUT+id+"-benchmark.png")
		times.sort()
		var lights:=0
		for light in academy.find_children("*","Light3D",true,false):
			if light.is_visible_in_tree():lights+=1
		metrics.append({"room":id,"forced_draw_readback_median_ms":times[12],"forced_draw_readback_p95_ms":times[22],"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"visible_tree_lights_including_offscreen":lights})
	# Actual in-engine pointer hover, then a real golem impact; never mark this human play.
	var hover:=InputEventMouseMotion.new();hover.position=academy.ui.hud.medallions[0].get_global_rect().get_center()
	academy.get_viewport().push_input(hover,true);await frames(50);shot("hud-hover")
	var before_hp: float=academy.player_model.hp;academy.player_model.invincible=false
	for i in 420:
		await frames(1)
		if academy.player_model.hp<before_hp:
			shot("actual-hit-0");await frames(3);shot("actual-hit-3");await frames(6);shot("actual-hit-9");break
	academy.player_model.invincible=true
	# Same real UI at three window sizes; only this hidden evidence window changes.
	academy.ui.open_research(true);academy.ui.composer.set_text("muta non gelidus aqua in gelidus")
	for size_ in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
		DisplayServer.window_set_size(size_);await frames(12);shot("research-"+str(size_.x)+"x"+str(size_.y))
	academy.ui.close_overlay();DisplayServer.window_set_size(Vector2i(1280,720));await frames(12)
	# Entry-card motion sequence, with the game continuing between actual frames.
	academy.ui.announce("旧水工库","入场动画检查")
	var previous:=0
	for offset in [1,12,30,90,210,270]:
		await frames(offset-previous);previous=offset;shot("card-motion-"+str(offset))
	academy.ui.hide();academy.set_process(false)
	for id in academy.views:
		academy.views[id].visible=true
		for mesh in academy.views[id].wall_meshes:mesh.visible=true
	for mesh in academy.hall_occluders:mesh.visible=true
	academy.camera.far=300;academy.camera.rotation_degrees=Vector3(-55,-18,0)
	academy.camera.position=Vector3(27,62,28);academy.camera.look_at(Vector3(44,0,-18));academy.camera.size=54
	await frames(3);shot("waterworks-building")
	var file:=FileAccess.open(OUT+("font-check-metrics.json" if "--font-check" in OS.get_cmdline_user_args() else "runtime-metrics.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"note":"Hidden Forward+ forced draw + GPU image readback. These costs are NOT visible-window FPS, and include readback synchronization.","resolution":"1280x720","font_paths":[Game.font_ui.resource_path,Game.font_title.resource_path],"font_ui_has_chinese":Game.font_ui.has_char("魔".unicode_at(0)),"samples":24,"rooms":metrics},"  "))
	print("ISSUES VISUAL REVIEW DONE")
	tree.quit()
