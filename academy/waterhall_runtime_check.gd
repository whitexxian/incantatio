extends Node
## Actual renderer captures from fixed diagnostic stations; not Blender renders.
var report:={"screens":[],"checks":[],"status":"integration in progress"}
var steam_seen:=false
const OUT="res://../../reports/academy/waterhall/runtime"

func run(a) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	report["architecture_revision"]=a.architecture.revision
	report["model_sha256"]=FileAccess.get_sha256("res://assets/models/waterhall.glb")
	report["view_sha256"]=FileAccess.get_sha256("res://academy/waterhall_view.gd")
	for i in 12:await get_tree().physics_frame
	if "--waterhall-test" in OS.get_cmdline_user_args():
		await _smoke(a)
		await _finish(a)
		return
	a.set_overlay(false)
	if "--waterhall-effects" in OS.get_cmdline_user_args():
		await _effects(a)
		await _finish(a)
		return
	if "--waterhall-motion" in OS.get_cmdline_user_args():
		await _stair_motion(a)
		await _finish(a)
		return
	if "--waterhall-probe" in OS.get_cmdline_user_args():
		await _probe(a)
		await _finish(a)
		return
	for entry in [
		["west-entry",Vector3(2.8,0,12),11.2],
		["machine-floor",Vector3(12,0,5.25),11.2],
		["gallery",Vector3(10,2.4,1),11.2],
		["S2-stair",Vector3(-2,1.2,6.8),11.2],
		["column-occlusion",Vector3(7.65,0,9),11.2],
		["S2-lower",Vector3(-2,0,12.65),11.2],
		["south-bank",Vector3(14,0,26),11.2]]:
		a.model.set_active(false);a.player_model.position=Vector2(entry[1].x,entry[1].z)*80;a.player_model.height=entry[1].y*80
		a.player_model.velocity=Vector2.ZERO;a.player_model.vertical_speed=0;a.camera.size=entry[2]
		a._sync_player(1,true);a.study_view.sync();a.study_view.update_occlusion(a.camera,a.player_view.position)
		await _capture(a,entry[0])
	# Complete outside envelope, strictly separated from the playable camera.
	a.camera.size=38;a.camera.position=Vector3(13,30,37);a.camera.look_at(Vector3(11,1,13))
	a.study_view.update_occlusion(a.camera,Vector3(13,0,28))
	await _capture(a,"exterior-diagnostic")
	var file:=FileAccess.open(OUT+"/capture-report.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"\t"));file.close()
	await _finish(a)

func _finish(a) -> void:
	reparent(get_tree().root)
	a.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()

func _capture(a,id: String) -> void:
	a.set_process(false)
	var was_active: bool=a.model.model_active
	a.model.set_active(false)
	for i in 5:await get_tree().physics_frame
	a._update_preview();a.ui._process(0)
	RenderingServer.force_draw(false)
	var im:=get_viewport().get_texture().get_image()
	var path: String=OUT+"/"+id+".png"
	var error:=im.save_png(path)
	report.screens.append({"id":id,"path":path,"error":error,"camera":str(a.camera.transform),"ortho_size":a.camera.size})
	print("WATERHALL_CAPTURE ",id," ",error)
	a.model.set_active(was_active)
	a.set_process(true)

func _smoke(a) -> void:
	assert(a.model.level.cast_range==420.0)
	assert(a.camera.projection==Camera3D.PROJECTION_ORTHOGONAL and is_equal_approx(a.camera.rotation_degrees.x,-55))
	a.toggle_wand();assert(a.wand_drawn)
	a.toggle_wand();assert(not a.wand_drawn)
	a.set_overlay(true);assert(not a.model.model_active)
	a.set_overlay(false);assert(a.model.model_active)
	a.return_to_entrance();assert(a.player_model.position==a.checkpoint)
	print("WATERHALL_INTEGRATION 7 checks passed: range/camera/holster/overlay/respawn")
	a.model.set_active(false)
	a.test_mode=false;a.save_path=OUT+"/save-roundtrip.json";a.save_progress(false);a.test_mode=true
	var saved: Dictionary=a.Store.load_file(a.save_path)
	assert(not saved.get("object_tags",{}).is_empty())
	a._restore_snapshot(saved)
	for i in 3:await get_tree().physics_frame
	assert(a.model.objects.filter(func(o):return o.get_meta("event","")=="w3").size()==26)
	assert(a.model.objects.filter(func(o):return o.get_meta("event","")=="w7").size()==36)
	var crate=a.model.objects.filter(func(o):return o.get_meta("event","")=="w3" and o.kind=="arca")[0]
	assert(crate.shape_node.shape.size==crate.size)
	a.model.set_active(true)
	a.player_model.invincible=true;a.player_model.position=crate.position+Vector2(0,-60)
	for i in 2:await get_tree().physics_frame
	assert(await _cast(a,"muta arca in rota"))
	a.player_model.position=Vector2(6,12.5)*80
	for i in 2:await get_tree().physics_frame
	var socket: Dictionary=a.model.plates.filter(func(p):return p.event=="w3")[0]
	assert(await _cast(a,"trahe rota ad hic",socket.rect.get_center()))
	for i in 260:await get_tree().physics_frame
	assert(a.model.gates[0].open>.7)
	a.player_model.position=Vector2(4,8)*80;a.player_model.height=0;a.player_model.move_input=Vector2.UP
	for i in 140:
		await get_tree().physics_frame
		if a.state.observed.has("w3"):break
	a.player_model.move_input=Vector2.ZERO
	assert(a.state.observed.has("w3"))
	assert(a.state.lv.objectives[0].done and not a.state.lv.objectives[1].done)
	print("WATERHALL_INTEGRATION 9 further checks passed: disk roundtrip/tags/size/original casts/gate/walk/objective")

## Lists every still-drawn mesh that crosses the actor's screen silhouette at
## fixed stations, so a cut that misses something names what it missed.
func _probe(a) -> void:
	var result:={}
	for entry in [["under-gallery",Vector3(12,0,1)],["under-gallery-east",Vector3(24.5,0,8)],["machine-floor",Vector3(12,0,5.25)],["S2-lower",Vector3(-2,0,12.65)],["west-entry",Vector3(2.8,0,12)]]:
		a.model.set_active(false)
		a.player_model.position=Vector2(entry[1].x,entry[1].z)*80;a.player_model.height=entry[1].y*80
		a._sync_player(1,true);a.study_view.sync();a.study_view.update_occlusion(a.camera,a.player_view.position)
		for i in 3:await get_tree().physics_frame
		var blockers:=[]
		for mesh in a.study_view.structure.find_children("*","MeshInstance3D",true,false):
			if not mesh.is_visible_in_tree() or mesh.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:continue
			if a.study_view._blocks_actor(mesh.global_transform*mesh.get_aabb(),a.camera,a.player_view.position):blockers.append(str(mesh.name))
		result[entry[0]]=blockers
		await _capture(a,"probe-"+entry[0])
	var file:=FileAccess.open(OUT+"/occlusion-probe.json",FileAccess.WRITE);file.store_string(JSON.stringify(result,"\t"));file.close()
	print("WATERHALL_PROBE ",JSON.stringify(result))

func _stair_motion(a) -> void:
	a.player_model.invincible=true
	a.player_model.position=Vector2(-2,11.8)*80;a.player_model.height=0;a.player_model.vertical_speed=0
	a.model.set_active(true);a.state.active=false
	var positions: Array=[]
	var frame:=0
	for direction in [Vector2.UP,Vector2.DOWN]:
		a.player_model.move_input=direction
		for n in 240:
			await get_tree().physics_frame
			var p: Vector2=a.player_model.position/80
			if n%15==0:
				a._sync_player(1,true);a.study_view.sync();a.study_view.update_occlusion(a.camera,a.player_view.position)
				positions.append({"x":p.x,"z":p.y,"height_m":a.player_model.height/80,"direction":str(direction)})
				await _capture(a,"stair-%03d"%frame);frame+=1
			if direction==Vector2.UP and p.y<2.7:break
			if direction==Vector2.DOWN and p.y>11.7:break
		a.player_model.move_input=Vector2.ZERO
		for i in 3:await get_tree().physics_frame
	var file:=FileAccess.open(OUT+"/stair-motion.json",FileAccess.WRITE);file.store_string(JSON.stringify(positions,"\t"));file.close()

func _cast(a,text: String,point:=Vector2.ZERO) -> bool:
	Game.save.slots[0]=text;a.select_slot(0);a.aim=point
	var error: String=a.cast_spell(text,point)
	if not error.is_empty():push_error("GPU cast rejected: "+error);return false
	for i in 180:
		await get_tree().physics_frame
		if a.player_model.chant.is_empty():return true
	return false

func _effects(a) -> void:
	a.player_model.invincible=true;a.wand_drawn=true;a.model.set_active(true)
	a.player_model.position=Vector2(15.5,5.25)*80;a.player_model.height=0
	a.model.steam_released.connect(func(_rect):steam_seen=true)
	for i in 100:await get_tree().physics_frame
	await _cast(a,"muta rota in gelidus")
	for i in 30:await get_tree().physics_frame
	a._sync_player(1,true);a.study_view.sync()
	await _capture(a,"effect-freeze")
	for i in 150:await get_tree().physics_frame
	await _cast(a,"trahe sphaera ad hic",Vector2(16.3,5.25)*80)
	for i in 110:await get_tree().physics_frame
	var golem=a.model._golem();var before: float=golem.hp_threshold
	await _cast(a,"iace sphaera ad hic",golem.draw_bounds().get_center())
	for i in 100:
		await get_tree().physics_frame
		if steam_seen:break
	for i in 7:await get_tree().physics_frame
	a._sync_player(1,true);a.study_view.sync()
	await _capture(a,"effect-hit-steam")
	var result:={"actual_steam_signal":steam_seen,"hp_before":before,"hp_after":golem.hp_threshold,"actual_hit":golem.hp_threshold<before,"simulation":"original begin_cast, physical projectile, real golem signal"}
	var file:=FileAccess.open(OUT+"/effect-check.json",FileAccess.WRITE);file.store_string(JSON.stringify(result,"\t"));file.close()
