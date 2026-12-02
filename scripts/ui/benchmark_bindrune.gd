extends RefCounted
static var dictionary: Dictionary={}
static var cache: Dictionary={}
static func texture(name: String) -> AtlasTexture:
	if cache.has(name):return cache[name]
	if dictionary.is_empty():dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/benchmark/runes.json")).frames
	var r: Dictionary=dictionary[name].frame
	var crop:=AtlasTexture.new();crop.atlas=load("res://assets/ui/benchmark/runes.png");crop.region=Rect2(r.x,r.y,r.w,r.h)
	cache[name]=crop
	return crop
static func summary(parsed: Dictionary) -> Array[String]:
	var result: Array[String]=[]
	if not parsed.ok:return result
	result.append("action_"+parsed.ast.verb)
	var subject: String=""
	var consequence: String=""
	for token in parsed.tokens:
		if token.role in ["目标","造物"]:subject=token.w;break
	if subject.is_empty():
		for token in parsed.tokens:
			if token.role.begins_with("目标·") or token.role.begins_with("造物·"):subject=token.w;break
	for token in parsed.tokens:
		if token.role in ["结果","参照"]:consequence=token.w;break
	if not subject.is_empty():result.append("subject_"+subject)
	if not consequence.is_empty():result.append("result_"+consequence)
	return result
