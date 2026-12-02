extends RefCounted
## Door-access acceptance only. Unlock fixture is explicitly NOT course completion.
## Preparation may position the persistent player in the hall near each door.
## Every counted entrance/exit is produced by move_input and original portal logic.
const SCALE:=80.0
var academy
var tree: SceneTree
var checks: Array=[]
var player_id:=0
var view_id:=0
var room_id:=""

static func run(root) -> Array:
	var test=load("res://academy/access_tests.gd").new()
	return await test._run(root)

func _run(root) -> Array:
	academy=root;tree=root.get_tree()
	player_id=academy.player_model.get_instance_id()
	view_id=academy.player_view.get_instance_id()
	var progress_before: Dictionary=Game.save.duplicate(true)
	var known_before: Dictionary=academy.known.duplicate(true)
	var save_path_before: String=academy.save_path
	var flags_before:={}
	for id in academy.states:flags_before[id]=academy.states[id].finished
	# The only fabricated progress is a temporary door-unlock fixture. Controller
	# completion, enemy HP, object state and spell rules are never set by this test.
	for id in Levels.order():Game.save.done[id]=true
	academy.save_path="res://../../reports/academy/access-test-save.json"
	academy.save_delay=-1
	print("ACCESS GROUP BEGIN: 15 physical door roundtrips; temporary door unlocks; NOT course completion")
	var room_count:=0
	for id in Levels.order():
		room_id=id
		if not academy.descriptors.has(id):
			_check(false,id+" access resident descriptor exists");continue
		room_count+=1
		await _room(id)
	_check(room_count==15,"access covers all 15 teaching/duel doors")
	var all_flags_unchanged:=true
	for id in flags_before:
		if academy.states[id].finished!=flags_before[id]:all_flags_unchanged=false
	_check(all_flags_unchanged,"access fixture never marks any course completed")
	var progress_after: Dictionary=Game.save.duplicate(true)
	progress_after.done=progress_before.done.duplicate(true)
	_check(progress_after==progress_before,"access walks preserve journal, seals, equipment and records")
	Game.save=progress_before
	academy.known=known_before
	academy.save_delay=-1
	academy.save_path=save_path_before
	academy.select_slot(academy.slot_index)
	_check(Game.save==progress_before,"temporary access unlocks restored before normal save")
	_check(_same_player(),"access all doors retain one model player and one visible player")
	print("ACCESS GROUP END checks=",checks.size()," failures=",checks.filter(func(item):return not item.pass).size())
	return checks

func _room(id: String) -> void:
	var desc: Dictionary=academy.descriptors[id]
	var world=academy.models[id]
	var controller=academy.states[id]
	var world_id: int=world.get_instance_id()
	var controller_id: int=controller.get_instance_id()
	var finished_before: bool=controller.finished
	var local_x: float=(float(desc.entry_column)+.5)*40
	var front: float=float(desc.front)*SCALE
	var global_x: float=float(desc.origin.x)*SCALE+local_x
	var approach:=Vector2(global_x,front+SCALE)
	# SETUP ONLY. This is outside the portal trigger (>0.32m), and cannot count as
	# an entrance or exit. Room crossing checks below never call _transfer/request.
	academy.player_model.move_input=Vector2.ZERO
	academy._transfer("hall",approach,false)
	await _frames(4)
	_check(academy.state==null and academy.player_model.position.distance_to(approach)<8,id+" access fixture starts one metre outside door")
	print("ACCESS PREP ",id," descriptor=",desc," model_size=",world.room_rect.size," player=",academy.player_model.position)
	var entered: bool=await _walk(Vector2(global_x,front-30),id,180)
	_check(entered,id+" walk inward across south door (first entry)")
	if not entered:return
	_check(_same_player() and academy.model==world and academy.player_model.get_parent()==world.obj_layer,id+" first entry reparents same player into resident world")
	var local_depth: float=world.room_rect.end.y
	var inner:=Vector2(local_x,local_depth-90)
	var inward: bool=await _walk(inner,"",100)
	_check(inward and academy.current_id==id,id+" doorstep connects to interior walking space")
	var exited: bool=await _walk(Vector2(local_x,local_depth+30),"hall",180)
	_check(exited,id+" walk outward through south door (first exit)")
	if not exited:return
	_check(_same_player() and academy.model==academy.hall and academy.player_model.get_parent()==academy.hall.obj_layer,id+" first exit returns same player to shared hall")
	await _walk(Vector2(global_x,front+SCALE),"",100)
	await _frames(4)
	var inactive_before: Dictionary=_resident_state(world,controller)
	await _frames(12)
	_check(_resident_state(world,controller)==inactive_before,id+" inactive resident preserves objects, mechanisms and completion")
	var revisited: bool=await _walk(Vector2(global_x,front-30),id,180)
	_check(revisited,id+" walk inward across same door (revisit)")
	if not revisited:return
	_check(academy.model.get_instance_id()==world_id and academy.state.get_instance_id()==controller_id,id+" revisit retains resident world and course controller")
	_check(controller.finished==finished_before,id+" revisit retains actual completion flag without completing course")
	_check(_same_player(),id+" revisit retains persistent player identities")
	var revisit_inward: bool=await _walk(inner,"",100)
	_check(revisit_inward and academy.current_id==id,id+" revisited doorstep connects to interior walking space")
	var left_again: bool=await _walk(Vector2(local_x,local_depth+30),"hall",180)
	_check(left_again,id+" walk outward through same door (second exit)")
	_check(_same_player(),id+" roundtrip retains persistent player")
	print("ACCESS DETAIL ",id," first_entry=",entered," first_exit=",exited," revisit=",revisited," second_exit=",left_again," actual_finished=",controller.finished," final_room=",academy.current_id," position=",academy.player_model.position)

func _walk(goal: Vector2, stop_room: String, budget: int) -> bool:
	var initial_room: String=academy.current_id
	var initial: Vector2=academy.player_model.position
	var traversed:=0.0
	var previous:=initial
	for frame in budget:
		if not stop_room.is_empty():
			if stop_room=="hall" and academy.state==null:
				academy.player_model.move_input=Vector2.ZERO
				await _frames(3);return true
			if academy.current_id==stop_room and academy.state!=null:
				academy.player_model.move_input=Vector2.ZERO
				await _frames(3);return true
		elif academy.player_model.position.distance_to(goal)<7:
			academy.player_model.move_input=Vector2.ZERO
			await _frames(3);return true
		if academy.current_id!=initial_room:
			break
		academy.player_model.move_input=(goal-academy.player_model.position).normalized()
		await tree.physics_frame
		if academy.current_id==initial_room:
			traversed+=academy.player_model.position.distance_to(previous)
			previous=academy.player_model.position
	academy.player_model.move_input=Vector2.ZERO
	await _frames(3)
	# Deferred normal portal transfers may finish on the final frame.
	var success: bool=(academy.state==null if stop_room=="hall" else academy.current_id==stop_room) if not stop_room.is_empty() else academy.current_id==initial_room and academy.player_model.position.distance_to(goal)<7
	if not success:
		print("ACCESS WALK FAIL ",room_id," from_room=",initial_room," expected_room=",stop_room," actual_room=",academy.current_id," from=",initial," goal=",goal," actual=",academy.player_model.position," height=",academy.player_model.height," moved=",traversed," chant=",academy.player_model.chant," budget=",budget)
	return success

func _resident_state(world,controller) -> Dictionary:
	var result:={"finished":controller.finished,"objects":[],"plates":[],"gates":[],"braziers":[]}
	for object in world.objects:
		if is_instance_valid(object):result.objects.append([object.get_instance_id(),object.alive,object.kind,object.substance,object.position,object.height,object.anchored,object.quals.duplicate(true)])
	for plate in world.plates:result.plates.append([plate.pressed,plate.weight])
	for gate in world.gates:result.gates.append([gate.open,gate.timer])
	for brazier in world.braziers:result.braziers.append(brazier.lit)
	if is_instance_valid(world.enemy):result.enemy=[world.enemy.get_instance_id(),world.enemy.alive,world.enemy.position,world.enemy.hp,world.enemy.substance]
	return result

func _same_player() -> bool:
	return is_instance_valid(academy.player_model) and is_instance_valid(academy.player_view) and academy.player_model.get_instance_id()==player_id and academy.player_view.get_instance_id()==view_id

func _frames(count: int) -> void:
	for frame in count:await tree.physics_frame

func _check(ok: bool,label: String) -> void:
	checks.append({"pass":ok,"check":label})
	print("PASS " if ok else "FAIL ",label)
