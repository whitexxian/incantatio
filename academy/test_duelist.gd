extends DuelAI
## Test input driver only: same movement brain, known vocabulary, real player casts.
var vocabulary := {}
var accepted:=0
func _think() -> void:
	var opts: Array=[]
	if not foe.has_q("gravis"):opts.append(["muta hostis in gravis",35.0])
	if vocabulary.has("ardens") and not foe.has_q("ardens") and foe.substance not in ["lapis","ferrum"]:opts.append(["muta hostis in ardens",45.0])
	if vocabulary.has("gelidus") and not me.quals.is_empty():opts.append(["muta ego in gelidus",12.0])
	if vocabulary.has("crea"):opts.append(["crea ferrum sphaera super hostis",30.0])
	for object in world.objects:
		if not object.alive or object.anchored or object.is_fixed() or object.heft()>Lex.IMMOVABLE:continue
		if not world.los(object.global_position,foe.global_position):continue
		if object.heft()<2.0:
			opts.append(["muta hic in ferrum",5.0,object.draw_bounds().get_center()])
		else:
			opts.append(["iace hic ad hostis",25.0+minf(25,object.heft())-object.global_position.distance_to(foe.global_position)/80,object.draw_bounds().get_center()])
	opts.sort_custom(func(a,b):return a[1]>b[1])
	for opt in opts:
		var parsed:=SpellParser.parse(opt[0],vocabulary)
		if not parsed.get("ok",false):continue
		var point: Vector2=opt[2] if opt.size()>2 else foe.global_position
		var plan:=Magic.plan(parsed.ast,world,me,point)
		if not plan.get("ok",false) or plan.cost>me.mana:continue
		if me.begin_cast(opt[0],parsed,point).is_empty():
			last_text=opt[0];accepted+=1;return
