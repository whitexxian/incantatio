extends RefCounted
## Independent regressions from asset-archive/tests/sim.gd (four alternate routes).
## Fixtures own their World2D and Wizard. Original objective/seal predicates are
## queried without running course completion or any journal/save callbacks.
const Model = preload("res://academy/model_world.gd")
const Store = preload("res://academy/academy_store.gd")
var checks: Array = []
var host: Node
var tree: SceneTree
var world
var wizard: Wizard
var observer: LevelScene
var known: Dictionary
var route: String
var casts_resolved := 0
var landed_on_crates: Array = []
var reached_stage := false
var current_viewport: SubViewport

static func run(academy) -> Array:
	var test = load("res://academy/alternate_tests.gd").new()
	return await test._run(academy)

func _run(academy) -> Array:
	tree = academy.get_tree()
	host = Node.new(); host.name = "AlternateSolutionFixtures"; academy.add_child(host)
	var original_player = academy.player_model
	var original_id: int = original_player.get_instance_id()
	var progress_before := JSON.stringify(Game.save)
	var snapshots_before := JSON.stringify(academy.room_snapshots)
	var routes := {
		"l2": [["cast", "trahe arca ad hic", Vector2(857,263)], ["wait",1.8],
			["walk",Vector2(521,310)], ["walk",Vector2(811,264)],
			["jump",Vector2(856,263)], ["wait",.32], ["jump",Vector2(927,263)], ["walk",Vector2(1100,260)]],
		"l7": [["cast","trahe lucerna ad hic",Vector2(677,260)], ["wait",6.2],
			["cast","trahe lucerna ad hic",Vector2(910,260)], ["wait",3.3],
			["walk",Vector2(620,260)], ["walk",Vector2(875,260)], ["jump",Vector2(956,260)], ["walk",Vector2(1140,260)]],
		"l8": [["cast","leva arca ad hic",Vector2(535,249)], ["wait",1.8],
			["cast","muta hic in gelidus",Vector2(535,236)],
			["cast","leva arca ad hic",Vector2(638,249)], ["wait",2.2],
			["cast","muta hic in gelidus",Vector2(638,236)],
			["walk",Vector2(467,250)], ["jump",Vector2(537,249)], ["wait",.3],
			["walk",Vector2(550,249)], ["jump",Vector2(637,249)], ["wait",.3],
			["walk",Vector2(652,249)], ["jump",Vector2(739,249)], ["walk",Vector2(1060,260)]],
		"l11": [["walk",Vector2(777,340)], ["jump",Vector2(820,340)], ["wait",.35],
			["cast","muta ego in levis",Vector2.ZERO], ["walk",Vector2(835,340)],
			["jump",Vector2(915,340)], ["walk",Vector2(1000,340)], ["walk",Vector2(1140,260)]]
	}
	for id in routes:
		if not academy.models.has(id):
			_check(false, id+" resident model exists");continue
		route=id
		await _fixture(academy.models[id].level.duplicate(true))
		for step in routes[id]:
			match step[0]:
				"cast": await _cast(step[1],step[2]*world.scene_factor)
				"wait": await _frames(ceili(float(step[1])*60))
				"walk": await _walk(step[1]*world.scene_factor,false)
				"jump": await _walk(step[1]*world.scene_factor,true)
		if id=="l2":
			# Keep the original crate route intact, then approach the relocated
			# north-wall door on foot in canonical model coordinates.
			await _walk(world.door.get_center(),false,false)
			var stable_frames:=0
			for frame in 60:
				await _frames(1)
				stable_frames=stable_frames+1 if _objectives_done() else 0
				if stable_frames>=32:break
			_check(stable_frames>=32,"l2 walks along platform to north door and holds original objective for 32 frames")
		else:
			await _frames(32)
		var objectives_ok := true
		for objective in observer.lv.get("objectives",[]):
			objectives_ok = observer._objective_done(objective) and objectives_ok
		_check(objectives_ok,id+" alternate route satisfies original objectives at real door")
		match id:
			"l2":
				_check(observer.seal_ok("no_target_ego") and casts_resolved==1,"l2 uses crate without targeting ego")
				_check(not landed_on_crates.is_empty() and reached_stage,"l2 physically lands on crate and elevated platform")
			"l7":
				_check(observer.seal_ok("untargeted_destroy:obex"),"l7 moving lamp burns untargeted wood screen")
				_check(observer.stats.casts.all(func(c):return c.text=="trahe lucerna ad hic") and casts_resolved==2,"l7 only moves lamp; no direct ignition spell")
			"l8":
				_check(observer.seal_ok("no_target_ego") and observer.seal_ok("used_pred:gelidus"),"l8 freezes bridge without targeting ego")
				_check(landed_on_crates.size()>=2,"l8 physically lands on two distinct frozen bridge crates")
				await _frozen_roundtrip()
			"l11":
				_check(observer.seal_ok("no_word:magnes") and observer.seal_ok("used_pred:levis"),"l11 uses lightness without magnetism")
				_check(not landed_on_crates.is_empty() and reached_stage,"l11 physically uses crate to reach platform")
		print("ALTERNATE DETAIL ",id," pos=",wizard.position," height=",wizard.height," crate_landings=",landed_on_crates.size()," casts=",casts_resolved)
		for object in world.objects:
			print("ALTERNATE OBJECT ",id," ",object.kind," pos=",object.position," height=",object.height," frozen=",object.has_q("gelidus")," alive=",object.alive)
		observer.free(); current_viewport.queue_free(); await _frames(2,false)
	_check(academy.player_model==original_player and original_player.get_instance_id()==original_id,"alternate fixtures preserve the unique academy player")
	_check(JSON.stringify(Game.save)==progress_before and JSON.stringify(academy.room_snapshots)==snapshots_before,"alternate fixtures do not change progress or resident snapshots")
	host.queue_free()
	return checks

func _fixture(data: Dictionary) -> void:
	current_viewport=SubViewport.new();current_viewport.size=Vector2i(2,2)
	current_viewport.world_2d=World2D.new();current_viewport.disable_3d=true
	current_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	current_viewport.gui_disable_input=true;current_viewport.handle_input_locally=false
	host.add_child(current_viewport)
	world=Model.new();current_viewport.add_child(world)
	wizard=Wizard.new();world.build_model(data,wizard)
	world.obj_layer.add_child(wizard);wizard.position=world.player_spawn
	wizard.setup(world,true);world.wizards.append(wizard)
	var path: String="res://art/rooms/"+str(data.id)+"-layout.json"
	if FileAccess.file_exists(path):
		var layout: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
		for footprint in Store._decode(layout.get("extra_collisions",[])):
			var body:=StaticBody2D.new();body.collision_layer=1;world.obj_layer.add_child(body)
			world._add_rect(body,footprint)
	observer=LevelScene.new();observer.world=world;observer.lv=data;observer.level_id=data.id
	known=Game.known_words_for(data.id)
	casts_resolved=0;landed_on_crates=[];reached_stage=false
	wizard.cast_finished.connect(_on_cast)
	world.object_destroyed.connect(observer._on_destroyed)
	world.set_active(true)
	_check(world.get_world_2d()!=host.get_viewport().world_2d and wizard.get_parent()==world.obj_layer,"%s fixture owns isolated physics and wizard" % data.id)
	await _frames(3)

func _on_cast(_who, text: String, plan: Dictionary) -> void:
	casts_resolved+=1
	var ast: Dictionary=plan.ast
	var kinds: Array=[];var ego:=false;var preds: Array=[]
	for target in plan.targets:
		kinds.append(target.kind);ego=ego or target==wizard
	for pred in ast.preds:preds.append(pred.w)
	observer.stats.casts.append({"text":text,"verb":ast.verb,"words":SpellParser.tokenize(text),"preds":preds,"kinds":kinds,"ego":ego,"foe":false})

func _cast(words: String, point: Vector2) -> void:
	var parsed:=SpellParser.parse(words,known,world.level.get("ban",[]))
	_check(parsed.ok,route+" parse "+words)
	if not parsed.ok:return
	var before:=casts_resolved
	var error:=wizard.begin_cast(words,parsed,point)
	_check(error.is_empty(),route+" cast accepted "+words+(" / "+error if not error.is_empty() else ""))
	if not error.is_empty():return
	await _frames(ceili(wizard.chant_time(parsed)*60)+7)
	_check(casts_resolved==before+1,route+" cast resolves "+words)

func _walk(goal: Vector2, jump: bool, stop_on_objectives:=true) -> void:
	if jump:wizard.jump_buffer=.15
	for frame in (120 if jump else 420):
		if (stop_on_objectives and _objectives_done()) or wizard.position.distance_to(goal)<7:break
		wizard.move_input=(goal-wizard.position).normalized()
		await _frames(1)
	wizard.move_input=Vector2.ZERO
	print("ALTERNATE STEP ",route," ","jump" if jump else "walk"," goal=",goal," pos=",wizard.position," h=",wizard.height)

func _objectives_done() -> bool:
	for objective in observer.lv.get("objectives",[]):
		if not observer._objective_done(objective):return false
	return true

func _frames(count: int, sample:=true) -> void:
	for frame in count:
		await tree.physics_frame
		if sample:
			var support: float=world.support_height(wizard.position,wizard.height)
			if absf(wizard.height-support)<1 and wizard.vertical_speed<=0:
				for object in world.objects:
					if object.alive and object.kind in ["arca","cubus"] and object.get_rect().grow(1).has_point(wizard.position):
						var surface: float=object.height+(18.0 if object.kind=="arca" else 20.0)
						if absf(surface-support)<1 and not object.get_instance_id() in landed_on_crates:
							landed_on_crates.append(object.get_instance_id())
			if world.ground_height(wizard.position)>1 and wizard.height>=world.ground_height(wizard.position)-1:reached_stage=true

func _frozen_roundtrip() -> void:
	var originals: Array=world.objects.filter(func(o):return o.alive and o.kind=="arca" and o.has_q("gelidus"))
	_check(originals.size()>=2,"l8 creates two frozen crate instances")
	var state: Dictionary=Store.capture_room(world,observer.stats,false)
	var path: String="res://../../reports/academy/alternate-frozen-save.json"
	var written: Error=Store.save_file(path,{"room":state})
	var payload: Dictionary=Store.load_file(path)
	_check(written==OK and payload.has("room"),"frozen fixture snapshot writes and reloads independent file")
	if not payload.has("room"):return
	var original_ids: Array=originals.map(func(o):return o.get_instance_id())
	var positions: Array=originals.map(func(o):return o.position)
	world.set_active(false)
	Store.restore_room(world,payload.room)
	await _frames(2,false)
	var restored: Array=world.objects.filter(func(o):return o.alive and o.kind=="arca" and o.has_q("gelidus"))
	_check(restored.size()==originals.size() and restored.all(func(o):return o.freeze and not o.get_instance_id() in original_ids and positions.any(func(p):return p.distance_to(o.position)<.01)),"frozen snapshot restores fresh frozen instances at original bridge positions")

func _check(ok: bool, label: String) -> void:
	checks.append({"pass":ok,"check":label})
	print("PASS " if ok else "FAIL ",label)



