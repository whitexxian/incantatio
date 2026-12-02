extends Node
## Contract checks for composed memory seals (academy/ui/seal.gd).
const Seal = preload("res://academy/ui/seal.gd")
const Kit = preload("res://academy/ui/ui_kit.gd")
const BOX := Vector2(64,64)
var checks := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error("MEMORY_SEAL_CHECK_FAILED "+message)
		get_tree().quit(1)
	assert(ok,message)
	checks += 1

func _touch(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for i in a.size()-1:
		for j in b.size()-1:
			if Geometry2D.segment_intersects_segment(a[i],a[i+1],b[j],b[j+1]) != null:return true
			for pair in [[a[i],b[j],b[j+1]],[a[i+1],b[j],b[j+1]],[b[j],a[i],a[i+1]],[b[j+1],a[i],a[i+1]]]:
				if Geometry2D.get_closest_point_to_segment(pair[0],pair[1],pair[2]).distance_to(pair[0]) < 0.01:return true
	return false

func _clusters(strokes: Array) -> int:
	var group: Array = range(strokes.size())
	for i in strokes.size():
		for j in range(i+1,strokes.size()):
			if group[i] != group[j] and _touch(strokes[i][0],strokes[j][0]):
				var old: int = group[j]
				for k in group.size():
					if group[k] == old:group[k] = group[i]
	var unique := {}
	for id in group:unique[id] = true
	return unique.size()

func _ready() -> void:
	var spells: Array = []
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../../reports/academy/course_manifest.json"))
	for course in manifest.courses:
		for step in course.get("reference_sim_steps",[]):
			if step[0] == "cast" and not step[1] in spells:spells.append(step[1])
	_check(spells.size() > 10,"reference spells loaded from the course manifest")
	_check(Lex.WORDS.keys().all(func(word):return Kit.seal_paths().has(word)),"every dictionary word has an authored component")
	for word in Lex.WORDS:
		_check(_clusters(Seal.layout(word,BOX)) == 1,"component joins the spine by itself: "+word)
		spells.append("leva "+word)
	for count in [9,10,13,16]:spells.append(" ".join(Lex.WORDS.keys().slice(0,count)))
	var prints := {}
	for spell in spells:
		var strokes := Seal.layout(spell,BOX)
		_check(_clusters(strokes) == 1,"one connected seal: "+spell)
		_check(strokes.all(func(stroke):return Array(stroke[0]).all(func(point):return Rect2(Vector2.ZERO,BOX).grow(0.01).has_point(point))),"seal stays inside its holder: "+spell)
		prints[spell] = str(strokes)
	var unique := {}
	for spell in prints:unique[prints[spell]] = true
	_check(unique.size() == prints.size(),"distinct spells give distinct seals")
	_check(str(Seal.layout("trahe liber ad hic",BOX)) != str(Seal.layout("trahe hic ad liber",BOX)),"token order changes the form")
	_check(Seal.layout("",BOX).is_empty(),"empty slot has no seal")
	print("MEMORY_SEAL_CHECKS ",checks," PASS spells=",spells.size())
	get_tree().quit()
