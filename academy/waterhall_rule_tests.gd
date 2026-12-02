extends Node
## CLI: Godot --headless --fixed-fps 60 --path versions/academy-continuous res://academy/waterhall_rule_tests.tscn
const Study=preload("res://academy/waterhall_world.gd")
var world
var wizard
var known: Dictionary={}
var failures:=0
var checks:=0
var viewport: SubViewport

func _ready() -> void:call_deferred("_run")

func check(value: bool,label: String) -> void:
	checks+=1
	if not value:failures+=1;push_error("WATERHALL_FAIL "+label)
	else:print("WATERHALL_PASS ",label)

func frames(n: int) -> void:
	for i in n:await get_tree().physics_frame

func walk(goal: Vector2,limit:=260) -> void:
	for i in limit:
		var offset: Vector2=goal-wizard.position
		if offset.length()<5:break
		wizard.move_input=offset.normalized()
		await get_tree().physics_frame
	wizard.move_input=Vector2.ZERO;wizard.velocity=Vector2.ZERO
	await frames(2)

func plan(text: String,point:=Vector2.ZERO) -> Dictionary:
	var parsed:=SpellParser.parse(text,known,[])
	if not parsed.get("ok",false):return {"ok":false,"msg":parsed.get("error",text)}
	return Magic.plan(parsed.ast,world,wizard,point)

func cast(text: String,point:=Vector2.ZERO) -> bool:
	var parsed:=SpellParser.parse(text,known,[])
	var error: String=wizard.begin_cast(text,parsed,point)
	if not error.is_empty():push_error("WATERHALL_CAST "+text+" "+error);return false
	var guard:=180
	while not wizard.chant.is_empty() and guard>0:await get_tree().physics_frame;guard-=1
	await frames(2)
	return guard>0

func first(event: String,kind: String):
	for object in world.objects:
		if object.alive and object.get_meta("event","")==event and object.kind==kind:return object
	return null

func fixture() -> void:
	if is_instance_valid(viewport):viewport.queue_free();await get_tree().process_frame
	viewport=SubViewport.new();viewport.size=Vector2i(2,2);viewport.world_2d=World2D.new();viewport.disable_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED;get_tree().root.add_child(viewport)
	world=Study.new();viewport.add_child(world);wizard=Wizard.new()
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://art/waterhall_manifest.json"))
	world.build_study(manifest,wizard);wizard.invincible=true;world.set_active(true)
	await frames(3)

func _run() -> void:
	for word in Lex.WORDS:known[word]=true
	get_tree().root.get_node("Preferences").persist=false
	get_tree().root.get_node("Sfx").muted=true
	get_tree().root.get_node("Music").stop();get_tree().root.get_node("Music").stream=null
	await fixture()
	if "--boss-only" in OS.get_cmdline_user_args():
		await boss_checks();await finish();return
	check(world.level.cast_range==420,"single shared 420px plan range")
	check(world.objects.filter(func(o):return o.get_meta("event","")=="w3").size()==26,"w3 original object count26")
	check(world.objects.filter(func(o):return o.get_meta("event","")=="w7").size()==36,"w7 original object count36")
	check(world.golem_powered(),"w7 socket initially powered on real zero-height bearing")
	check(world.gates.size()==1 and world.gates[0].open==0,"w7 socket does not open w3 gate")
	check(world.objects.filter(func(o):return o.get_meta("event","")=="return_bridge" and o.kind=="unda").size()==312,"tailrace contains312 real static water cells")
	check(not world.flowing.has(Vector2i(28,45)),"tailrace has no invented flow source")
	var lower:=Vector2(25,7)*80
	check(world.heightfield(lower,0)==0 and world.heightfield(lower,192)==192,"sameXZ lower and upper supports independent")
	wizard.position=lower;wizard.height=0;await frames(20)
	check(wizard.height==0,"ground player not pulled onto gallery")
	wizard.height=192;await frames(20)
	check(is_equal_approx(wizard.height,192),"upper player stays on gallery")
	var high=world.spawn_object("cubus","lapis",lower+Vector2(0,80),{"height":192})
	var low=world.spawn_object("cubus","lapis",lower+Vector2(0,80),{"height":0})
	await frames(15)
	check(is_equal_approx(high.height,192) and is_equal_approx(low.height,0),"two objects at sameXZ keep different floors")
	wizard.position=lower;wizard.height=0;wizard.lev_time=1.5;wizard.lev_height=240
	await frames(100)
	check(wizard.height+88<=168.7,"existing1.1m capsule stops at real gallery underside")
	wizard.lev_time=0;wizard.height=192
	world.set_aim_surface(Vector2(25,9)*80,192)
	var create:=plan("crea lapis gelidus ad hic",Vector2(25,9)*80)
	check(create.ok and is_equal_approx(world.ground_height(create.pos),192),"picked upper floor used for creation plan")
	var far:=Vector2(3,28)*80
	check(not plan("crea lapis gelidus ad hic",far).ok,"distant creation preview respects420px")
	var error: String=wizard.begin_cast("crea lapis gelidus ad hic",SpellParser.parse("crea lapis gelidus ad hic",known),far)
	check(not error.is_empty() and wizard.chant.is_empty(),"distant creation execution rejected before chanting")
	check(await cast("crea lapis gelidus ad hic",Vector2(25,9)*80),"near creation executes within420px")
	check(world.objects.any(func(o):return o.alive and o.conjured and o.position.distance_to(Vector2(25,9)*80)<2 and is_equal_approx(o.height,192)),"actual created block uses picked upper surface")
	world.clear_aim_surface()
	check(world.query_entity==wizard,"physics restores player query context")
	check(world.box_clear(Vector2(15,12)*80,Vector2(10,10),RID()),"clearance beyond legacy1280x520 bounds")
	# Exact authored S2 tread profile; the original global jump rule stays intact.
	check(is_equal_approx(world.heightfield(Vector2(-2,3.2)*80,192),180),"first actual S2 tread2.25m")
	wizard.position=Vector2(-2,10.8)*80;wizard.height=0
	await walk(Vector2(-2,2.65)*80)
	print("S2_RESULT ",wizard.position/80," height=",wizard.height)
	check(wizard.height>170 and wizard.position.y<3.5*80,"walk original player up real S2 steps")
	await walk(Vector2(-2,10.8)*80)
	check(wizard.height<2 and wizard.position.y>10.5*80,"walk down real S2 steps to original ground")
	world.set_respawn(world.spawn_ground+Vector2(48,0),0)
	wizard.height=-50;wizard._respawn()
	check(is_equal_approx(wizard.height,0),"falling player respawns with explicit ground support height")
	wizard.position=Vector2(14,20.8)*80;wizard.height=0
	var water=world.objects.filter(func(o):return o.kind=="unda" and o.position.distance_to(Vector2(14.25,21.75)*80)<2)[0]
	check(await cast("muta hic in gelidus",water.draw_bounds().get_center()),"actual tailrace water can be frozen")
	check(world.heightfield(water.position,0)==0,"tailrace frozen water supports at visible waterline0")
	check(await cast("muta hic in ardens",water.draw_bounds().get_center()),"actual tailrace ice can thaw")
	check(is_equal_approx(world.heightfield(water.position,0),-144),"open tailrace supports at actual manifest1.8m bed")
	# Return bridge is too far from south bank; same plan/execute range.
	wizard.position=Vector2(14,24.65)*80;wizard.height=0
	var rope=first("return_bridge","funis")
	check(not plan("muta funis in ardens",rope.draw_bounds().get_center()).ok,"south bank cannot release bridge remotely")
	wizard.position=Vector2(14,20.5)*80;await frames(2)
	check(await cast("muta funis in ardens",rope.draw_bounds().get_center()),"north-side in-range real rope cast")
	await frames(180)
	check(world.event_done("return_bridge"),"burned actual rope lowers public bridge")
	wizard.position=Vector2(14,21.0)*80;wizard.height=0;wizard.move_input=Vector2.DOWN
	await frames(120);wizard.move_input=Vector2.ZERO
	check(wizard.position.y>24.8*80 and wizard.height>=0,"walk bridge both banks without falling through .04m lip")
	wizard.move_input=Vector2.UP;await frames(120);wizard.move_input=Vector2.ZERO
	check(wizard.position.y<21.5*80 and wizard.height>=0,"walk public bridge back from south ground")
	await fixture()
	# Both event groups remain ordinary Magic candidates, with no event filter.
	wizard.position=Vector2(6.5,8.5)*80
	var all_wheels:=Magic.resolve_np(SpellParser.parse("muta omnis rota in lignum",known).ast.targets[0],world,wizard,Vector2.ZERO)
	check(all_wheels.size()==2,"omnis selection sees both original event wheels")
	var crate=first("w3","arca")
	wizard.position=crate.position+Vector2(0,-60);await frames(2)
	check(await cast("muta arca in rota"),"original w3 crate becomes a wheel")
	var socket: Dictionary=world.plates.filter(func(p):return p.event=="w3")[0]
	wizard.position=Vector2(6.0,12.5)*80;await frames(2)
	check(await cast("trahe rota ad hic",socket.rect.get_center()),"in-range transformed wheel pull to original socket")
	await frames(260)
	print("W3_RESULT wheel=",crate.position/80," h=",crate.height," glide=",crate.glide_time," path=",crate.path," socket=",socket.rect)
	check(socket.pressed and world.gates[0].open>.7,"w3 wheel opens only w3 gate")
	# Steam is physical equipment volume: foreign objects inside are affected,
	# outside and above the real gallery cover retain their frozen state.
	var inside=world.spawn_object("rota","lignum",Vector2(12,4)*80,{"quals":["gelidus"]});inside.set_meta("event","w3")
	var outside=world.spawn_object("rota","lignum",Vector2(5,12)*80,{"quals":["gelidus"]});outside.set_meta("event","w7")
	var covered=world.spawn_object("rota","lignum",Vector2(12,1.8)*80,{"quals":["gelidus"],"height":192})
	world._golem_vent(world._golem())
	check(not inside.has_q("gelidus") and outside.has_q("gelidus") and covered.has_q("gelidus"),"steam respects geometric volume/cover, no event immunity")
	check(not world.encounter_active,"boss does not attack before approach or targeting")
	wizard.position=world.encounter_start;await frames(2)
	check(world.encounter_active,"entering equipment region activates encounter")
	await boss_checks()
	await finish()

func boss_checks() -> void:
	await fixture()
	wizard.position=Vector2(15.5,5.25)*80;wizard.height=0
	world.golem_timer=.01;await frames(100)
	check(world.objects.any(func(o):return o.alive and o.has_meta("golem_shot")),"powered original golem actually launches a stone")
	var golem=world._golem()
	for hit in 3:
		check(await cast("muta rota in gelidus"),"freeze original boss wheel in420px round"+str(hit+1))
		await frames(180 if hit==0 else 5)
		check(not world.golem_powered(),"frozen original wheel cuts boss power round"+str(hit+1))
		check(await cast("trahe sphaera ad hic",Vector2(16.3,5.25)*80),"stage original stone in range round"+str(hit+1))
		await frames(110)
		var before: float=golem.hp_threshold
		check(await cast("iace sphaera ad hic",golem.draw_bounds().get_center()),"actual original stone throw round"+str(hit+1))
		await frames(90)
		var after: float=golem.hp_threshold if is_instance_valid(golem) and golem.alive else 0.0
		check(is_equal_approx(after,before-1),"original impact removes exactly one of three plates round"+str(hit+1))
		if hit<2:
			check(not first("w7","rota").has_q("gelidus"),"actual hit vents and thaws original wheel round"+str(hit+1))
	check(world.event_done("w7"),"three actual impacts defeat original golem")
	await fixture()
	wizard.position=Vector2(18.0,5.25)*80;wizard.height=0;await frames(2)
	check(await cast("muta rota in charta"),"original wheel can become paper within420px")
	check(await cast("muta rota in ardens"),"original paper wheel can burn")
	await frames(300)
	check(first("w7","rota")==null and not world.golem_powered(),"burning paper wheel permanently destroys power supply")
	world._golem_vent(world._golem());await frames(10)
	check(first("w7","rota")==null and not world.golem_powered(),"steam never resurrects burned paper wheel")
	check(not world.event_done("w7"),"power cutoff alone does not fabricate boss victory")

func finish() -> void:
	print("WATERHALL_RESULT ",checks," checks ",failures," failures")
	viewport.queue_free();await get_tree().process_frame;await get_tree().process_frame
	get_tree().quit(1 if failures else 0)

