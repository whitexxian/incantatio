extends Node
## Chapter one acceptance in the live rule planes: every room is solved with real
## casts and real walking. Only door access to the prologue is granted by fixture.
var academy
var failures := 0
var checks: Array = []
const C := 40.0

func run(root) -> void:
	academy = root
	check(Levels.order().all(func(id):return Game.is_done(id) and academy.states[id].finished),"development chapter entry keeps prologue unlock and resident completion states consistent")
	seed(4417)
	await frames(8)
	var chapter = academy.chapter
	check(not academy.request_enter("w2"),"flooded sluice is sealed before the greenhouse is done")
	check(not academy.request_enter("w7"),"golem hall is sealed at the start")
	await hall(Vector2(44,-3))
	await walk(Vector2(44,-7)*80.0,220)
	check(academy.player_model.position.y > -5.3*80.0,"spine gate holds before the greenhouse is done")

	# Unscripted hooks: the chapter opens in the passage, a room speaks on first entry.
	academy.scripted = false
	await hall(Vector2(22,1.5))
	await frames(4)
	check(academy.ui.overlay_kind == "dialogue" and academy.story_seen.has("c1_opening"),"walking into the east passage opens the chapter")
	academy.ui.close_overlay()
	academy._transfer("w5",academy.models.w5.player_spawn,false)
	check(academy.ui.overlay_kind == "dialogue" and academy.story_seen.has("w5"),"a waterworks room narrates itself on first entry")
	academy.ui.close_overlay()
	academy.scripted = true
	await leave()

	# w0: dead water cannot be made to turn the wheel with prologue words.
	await enter("w0")
	check(not academy.cast_spell("muta aqua in gelidus",Vector2.ZERO).is_empty(),"aqua is not yet a known word in the mill")
	await cast("muta hic in gelidus",cell(6,6))
	await cast("muta hic in ardens",cell(6,6))
	await cast("muta hic in ardens",cell(6,5))
	await frames(90)
	check(not academy.model.frozen.has(Vector2i(6,6)) and not academy.model.objects.any(func(o):return o.kind == "unda" and o.has_q("ardens")),"fire thaws ice but never sets water alight")
	check(not socket_turning() and not academy.state.finished,"dead mill stays shut without a word for flowing")
	check(not academy.cast_spell("muta aqua in fluens",Vector2.ZERO).is_empty(),"fluens is refused before it is learned")
	await leave()

	# w1: water turns a walker back; ice carries him.
	await enter("w1")
	check(academy.known.has("aqua"),"greenhouse teaches aqua")
	await walk(cell(15,7),200)
	check(academy.player_model.position.x < 13*C,"open water turns a walker back at the bank")
	check(academy.cast_spell("muta omnis aqua in gelidus",Vector2.ZERO).contains("法力不足"),"freezing the whole pool costs more than a full reserve")
	await cast("leva aqua")
	check(academy.model.objects.all(func(o):return o.kind != "unda" or (o.lev_time <= 0.0 and o.height == 0.0)),"water cannot be lifted")
	for x in range(13,17):await cast("muta hic in gelidus",cell(x,7))
	check(range(13,17).all(func(x):return academy.model.ground_height(cell(x,7)) == 0.0),"frozen cells become ground")
	check(academy.model.ground_height(cell(13,6)) < 0.0,"only the named cells freeze")
	await walk(cell(19,7),400)
	await walk(academy.model.door.get_center(),400)
	await frames(50)
	check(academy.states.w1.finished,"greenhouse crossed on ice")
	await leave()
	await hall(Vector2(44,-3))
	await frames(120)
	await walk(Vector2(44,-7)*80.0,300)
	check(academy.player_model.position.y < -6.5*80.0,"spine gate opens once the greenhouse is done")

	# w2: a lamp thaws the dam, the stream reaches the wheel, the gate opens.
	await enter("w2")
	check(academy.known.has("rota") and not socket_turning(),"sluice teaches rota; its wheel stands still behind the ice")
	check(not academy.model.flowing.has(Vector2i(6,8)) and academy.model.flowing.has(Vector2i(6,2)),"water runs only as far as the ice dam")
	await cast("trahe lucerna super hic",cell(5,3))
	await frames(260)
	check(academy.model.flowing.has(Vector2i(6,8)) and socket_turning(),"thawed dam lets the stream turn the wheel")
	check(not academy.model.objects.any(func(o):return o.alive and o.kind == "lucerna" and o.has_q("ardens")),"lamp that sank into the water is put out")
	await walk(cell(20,6),400)
	await walk(academy.model.door.get_center(),400)
	await frames(50)
	check(academy.states.w2.finished,"sluice passed")
	await leave()
	check(Game.is_unlocked("w3") and Game.is_unlocked("w4") and not Game.is_unlocked("w5"),"both branches open together, main sluice still sealed")

	# East gallery is the only way round until the bridge is lowered.
	await hall(Vector2(44,-13.5))
	check(not academy.cast_spell("muta funis in ardens",Vector2.ZERO).is_empty(),"bridge rope is out of reach from the near bank")
	await walk(Vector2(44,-16)*80.0,200)
	check(academy.player_model.position.y > -14.4*80.0,"channel across the spine cannot be walked")
	await hall(Vector2(64,-9.5))
	await frames(120)
	await walk(Vector2(64,-20.5)*80.0,900)
	check(academy.player_model.position.y < -19.5*80.0,"east gallery leads round to the branch rooms")

	# w3: an empty socket takes a wheel made from a crate.
	await enter("w3")
	await cast("muta arca in rota")
	check(academy.model.objects.any(func(o):return o.alive and o.kind == "rota" and o.substance == "lignum"),"crate becomes a wooden wheel")
	await cast("trahe rota ad hic",cell(7,6))
	await frames(240)
	check(socket_turning(),"wheel seated beside running water turns")
	await walk(cell(20,6),400)
	await walk(academy.model.door.get_center(),400)
	await frames(50)
	check(academy.states.w3.finished,"west sluice passed")
	await leave()

	# w4: the rope is out of range from the door, within range from the bank.
	await enter("w4")
	check(academy.known.has("funis"),"drawbridge room teaches funis")
	academy._on_player_lost()
	await frames(6)
	check(academy.state == null and academy.player_model.position.distance_to(Vector2(46+3.25,-22+1.2)*80.0) < 30.0 and academy.player_model.hp == academy.player_model.max_hp,"a fall in the waterworks wakes him outside that room's door")
	await enter("w4")
	check(academy.cast_spell("muta funis in ardens",Vector2.ZERO).contains("范围"),"rope is out of range from the door")
	await walk(cell(11,6),300)
	check(academy.model.ground_height(cell(15,6)) < 0.0,"raised bridge leaves the pit open")
	await cast("muta funis in ardens")
	await frames(150)
	check(academy.model.bridges[0].down and academy.model.ground_height(cell(15,6)) == 0.0,"burnt rope drops the bridge over the pit")
	await walk(cell(20,6),400)
	await walk(academy.model.door.get_center(),400)
	await frames(50)
	check(academy.states.w4.finished,"drawbridge crossed")
	await leave()
	check(Game.is_unlocked("w5") and Game.is_unlocked("w6") and not Game.is_unlocked("w7"),"main sluice and store room open after both branches")

	# The spine bridge is lowered from the far side and stays down.
	await hall(Vector2(44,-18.9))
	await cast("muta funis in ardens")
	await frames(150)
	check(chapter.bridge_down and academy.story_seen.has("c1_bridge"),"spine drawbridge lowered from the inside")
	await walk(Vector2(44,-12.5)*80.0,500)
	check(academy.player_model.position.y > -13.2*80.0,"lowered bridge is a walkable shortcut")

	# w5: move first, then make heavy.
	await enter("w5")
	await cast("trahe liber ad hic",cell(12.5,6))
	await frames(260)
	check(not academy.model.plates[0].pressed,"a paper book does not press the scale")
	await cast("muta liber in ferrum et gravis")
	await frames(40)
	check(academy.model.plates[0].pressed,"iron and heavy on the island presses the scale")
	await walk(cell(5,1),300)
	await walk(cell(20,1),600)
	await walk(cell(20,6),300)
	await walk(academy.model.door.get_center(),400)
	await frames(50)
	check(academy.states.w5.finished,"main sluice passed")
	await leave()

	# w6: two mechanisms, one sentence. Also survives a snapshot round trip.
	await enter("w6")
	await cast("muta omnis gelidus et funis in ardens")
	await frames(240)
	check(academy.model.plates.all(func(plate):return plate.pressed),"one sentence thaws the dam and drops the weight")
	var store = load("res://academy/academy_store.gd")
	var snapshot: Dictionary = store.capture_room(academy.model,academy.state.stats,false)
	var water_before: int = academy.model.objects.filter(func(o):return o.kind == "unda").size()
	store.restore_room(academy.model,snapshot)
	await frames(12)
	check(academy.model.objects.filter(func(o):return o.alive and o.kind == "unda").size() == water_before and academy.model.plates.all(func(plate):return plate.pressed) and not academy.model.objects.any(func(o):return o.alive and o.kind == "funis"),"snapshot restores water, wheel, fallen weight and the missing rope")
	await walk(cell(20,10),400)
	await walk(cell(21,6),300)
	await walk(academy.model.door.get_center(),400)
	await frames(50)
	check(academy.states.w6.finished,"store room passed")
	await leave()

	# w7: armour holds while the wheel turns; three blows while it is stopped.
	check(Game.is_unlocked("w7"),"golem hall opens after the main sluice")
	await enter("w7")
	check(not academy.player_model.invincible,"the golem hall can hurt")
	var golem = academy.model._golem()
	check(golem != null and academy.model.golem_powered(),"golem is driven by the turning wheel")
	await frames(310)
	check(academy.model.objects.any(func(o):return o.alive and o.has_meta("golem_shot")),"running golem hurls a stone at the intruder")
	await frames(90)
	print("GOLEM FIRST SHOT hp=",academy.player_model.hp)
	check(academy.player_model.hp < 100.0,"the stone hurts")
	await walk(cell(8,7),300)
	for blow in 3:
		await cast("muta hic in gelidus",cell(10,2))
		await frames(20)
		check(not academy.model.golem_powered(),"frozen channel stops the wheel (round %d)"%(blow+1))
		if blow == 0:
			await cast("muta hic in charta",golem.draw_bounds().get_center())
			check(golem.substance == "ferrum","golem shell is not rewritten by muta")
		await cast("trahe sphaera ad hic",cell(10,7))
		await frames(100)
		await cast("iace sphaera ad hic",golem.draw_bounds().get_center())
		await frames(70)
		check(not is_instance_valid(golem) or not golem.alive or golem.hp_threshold == 2.0-blow,"stopped golem takes the blow (round %d)"%(blow+1))
		if blow < 2:check(academy.model.golem_powered(),"steam thaws the channel and the golem runs again (round %d)"%(blow+1))
		if blow == 0:
			await cast("trahe sphaera ad hic",cell(10,7))
			await frames(40)
			await cast("iace sphaera ad hic",golem.draw_bounds().get_center())
			await frames(50)
			check(golem.hp_threshold == 2.0,"a blow glances off the running golem")
	await frames(60)
	check(academy.states.w7.finished and academy.player_model.alive,"golem stopped")
	check(academy.known.has("fluens"),"the golem's rune teaches fluens")
	await leave()

	# Back to the dead mill with the new word.
	await enter("w0")
	await cast("solve omnis aqua")
	await cast("muta aqua in fluens")
	await frames(40)
	check(socket_turning(),"water told to flow turns the mill wheel")
	await walk(cell(20,6),400)
	await walk(academy.model.door.get_center(),400)
	await frames(50)
	check(academy.states.w0.finished,"dead mill opened on the return visit")
	check(academy.chapter.ORDER.all(func(id):return Game.is_done(id)),"all eight chapter rooms completed")
	await leave()
	academy.save_progress(false)
	var saved: Dictionary = store.load_file(academy.save_path)
	check(saved.get("story",{}).has("c1_bridge") and academy.chapter.ORDER.all(func(id):return saved.rooms.has(id)) and saved.learned.has("fluens"),"save keeps the bridge, the rooms and the new words")
	var spoken := 0
	var expected := 2
	for lines in [chapter.OPENING,chapter.BRIDGE]:
		academy.ui.show_dialogue("",lines);spoken += int(academy.ui.overlay_kind == "dialogue");academy.ui.close_overlay()
	for id in chapter.ORDER:
		for lines in [chapter.INTRO.get(id,[]),chapter.AFTER.get(id,[])]:
			expected += 1
			if lines.is_empty():continue
			academy.ui.show_dialogue("",lines);spoken += int(academy.ui.overlay_kind == "dialogue");academy.ui.close_overlay()
	check(spoken == expected,"every chapter room has entry and completion narration that opens as dialogue")
	academy.ui.open_map()
	await frames(2)
	check(academy.ui.overlay_kind == "map" and academy.ui.modal.get_child(0).plan.rooms.size() == 24,"guide lists the eight waterworks rooms with the academy")
	academy.ui.toggle_grimoire()
	await frames(2)
	check(academy.ui.overlay_kind == "grimoire","grimoire opens with the chapter's words and water laws")
	academy.ui.close_overlay()
	for word in chapter.WORDS:
		var parsed := SpellParser.parse("muta hic in "+word,academy.known)
		check(parsed.ok == (word in ["rota","fluens"]),"only rota and fluens can be a result: "+word)
	check(not SpellParser.parse("crea aqua cubus",academy.known).ok and not SpellParser.parse("crea funis",academy.known).ok and SpellParser.parse("crea lignum rota",academy.known).ok,"water and rope cannot be conjured, a wheel can")
	finish()

func cell(x: float, y: float) -> Vector2:
	return Vector2(x+.5,y+.5)*C

func socket_turning() -> bool:
	return academy.model.plates.any(func(plate):return plate.get("socket",false) and plate.pressed)

func enter(id: String) -> void:
	var ok: bool = academy.request_enter(id,true)
	await frames(10)
	check(ok and academy.current_id == id,"enter "+id)

func leave() -> void:
	academy.player_model.move_input = Vector2.ZERO
	await frames(30)
	academy.request_hall()
	await frames(10)

func hall(metres: Vector2) -> void:
	# Setup only: place the player in the shared corridor plane.
	academy.player_model.move_input = Vector2.ZERO
	academy._transfer("hall",metres*80.0,false)
	await frames(6)

func cast(text: String, point := Vector2.ZERO) -> void:
	var error: String = academy.cast_spell(text,point)
	check(error.is_empty(),"cast accepted: "+text+(" / "+error if not error.is_empty() else ""))
	if error.is_empty():
		await frames(ceili(academy.player_model.chant_time(SpellParser.parse(text,academy.known))*60)+10)

func walk(goal: Vector2, budget := 400) -> void:
	var wizard: Wizard = academy.player_model
	for frame in budget:
		if wizard.position.distance_to(goal) < 7:break
		wizard.move_input = (goal-wizard.position).normalized()
		await get_tree().physics_frame
	wizard.move_input = Vector2.ZERO
	await frames(3)

func frames(count: int) -> void:
	for i in count:await get_tree().physics_frame

func check(ok: bool, label: String) -> void:
	checks.append({"pass":ok,"check":label})
	if not ok:failures += 1
	print("PASS " if ok else "FAIL ",label)

func finish() -> void:
	var file := FileAccess.open("res://../../reports/academy/chapter1-results.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"failures":failures,"checks":checks},"  "))
	print("CHAPTER TEST DONE failures=",failures)
	get_tree().quit(1 if failures else 0)
