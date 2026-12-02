class_name SpellParser
extends RefCounted
## Grammar:
##   spell  := VERB np_list clause*
##   np_list:= np ("et" np)*
##   np     := ["omnis"] desc* [KIND | PRON] ["prope" np]
##   desc   := ["non"] (MAT | QUAL)
##   clause := "in" pred ("et" pred)*  |  ("ad" | "ab" | "super") np
##   pred   := ["non"] QUAL | MAT | KIND


class P:
	var toks: Array = []
	var info: Array = []
	var i := 0
	var errors: Array = []
	var expect := ""

	func peek() -> String:
		return toks[i] if i < toks.size() else ""

	func ppos() -> String:
		return Lex.pos_of(peek())

	func at_end() -> bool:
		return i >= toks.size()

	func err(msg: String, idx: int = -1) -> void:
		errors.append({"msg": msg, "idx": idx})

	func role(idx: int, r: String) -> void:
		if idx >= 0 and idx < info.size():
			info[idx]["role"] = r


static func tokenize(text: String) -> Array:
	var out: Array = []
	for p in text.strip_edges().to_lower().replace(",", " ").replace(".", " ").split(" ", false):
		out.append(p)
	return out


## known: Dictionary of allowed words (null = all). banned: Array of forbidden words.
static func parse(text: String, known = null, banned: Array = []) -> Dictionary:
	var p := P.new()
	p.toks = tokenize(text)
	for w in p.toks:
		p.info.append({"w": w, "pos": Lex.pos_of(w), "role": ""})
	var res := {"ok": false, "empty": p.toks.is_empty(), "errors": p.errors, "tokens": p.info, "ast": {}, "expect": ""}
	if p.toks.is_empty():
		res["expect"] = "动词（leva、trahe、muta……）"
		return res
	for k in p.toks.size():
		var w: String = p.toks[k]
		if Lex.pos_of(w) == "":
			var s := Lex.suggest(w, known)
			p.err("不认识的词「%s」%s" % [w, ("，是想说 %s 吗？" % s) if s != "" else ""], k)
		elif known != null and not known.has(w):
			p.err("你还没有学会「%s」" % w, k)
		elif banned.has(w):
			p.err("此处的结界禁止使用「%s」" % w, k)
	if not p.errors.is_empty():
		return res

	var ast := {"verb": "", "targets": [], "preds": [], "anchor": {}}
	if p.ppos() != "verb":
		p.err("咒语必须以动词开头（%s 是%s）" % [p.peek(), Lex.POS[p.ppos()]["zh"]], 0)
		return res
	ast["verb"] = p.peek()
	p.role(0, "动作")
	p.i += 1
	var verb: String = ast["verb"]
	var trole := "造物" if verb == "crea" else "目标"

	if p.at_end():
		p.expect = "创造什么（材质 / 性质 / 形体）" if verb == "crea" else "目标（名词、代词、omnis……）"
		res["expect"] = p.expect
		return res
	ast["targets"] = _np_list(p, trole)
	if not p.errors.is_empty():
		res["expect"] = p.expect
		return res

	while not p.at_end():
		var w := p.peek()
		var wp := p.ppos()
		if w == "in":
			p.role(p.i, "→结果")
			p.i += 1
			if not ast["preds"].is_empty():
				p.err("一句咒语只能有一个 in（用 et 叠加结果）", p.i - 1)
				break
			ast["preds"] = _pred_list(p)
			if not p.errors.is_empty():
				break
		elif wp == "loc":
			if not ast["anchor"].is_empty():
				p.err("一句咒语只能有一个方位（ad / ab / super）", p.i)
				break
			var idx := p.i
			p.role(idx, "方位")
			p.i += 1
			if p.at_end():
				p.expect = "方位的参照物（名词或代词）"
				break
			var np := _np(p, "参照")
			if np.is_empty():
				break
			ast["anchor"] = {"prep": w, "np": np}
		else:
			if wp in ["mat", "qual", "kind", "pron"]:
				p.err("「%s」放错了位置：修饰词要放在名词之前，结果要放在 in 之后" % w, p.i)
			elif w == "non" or w == "omnis":
				p.err("「%s」放错了位置：它要放在名词之前" % w, p.i)
			elif wp == "verb":
				p.err("一句咒语只能有一个动词（%s 多余）" % w, p.i)
			else:
				p.err("「%s」在这里讲不通" % w, p.i)
			break

	if p.errors.is_empty() and p.expect == "":
		_validate(p, ast)
	res["expect"] = p.expect
	if p.errors.is_empty() and p.expect == "":
		res["ok"] = true
		res["ast"] = ast
	return res


static func _np_list(p: P, role: String) -> Array:
	var out: Array = []
	while true:
		var np := _np(p, role)
		if np.is_empty():
			return out
		out.append(np)
		if p.peek() == "et":
			p.role(p.i, "并列")
			p.i += 1
			if p.at_end():
				p.expect = "et 之后的另一个名词短语"
				return out
			continue
		break
	return out


static func _np(p: P, role: String) -> Dictionary:
	var np := {"det": "", "descs": [], "head": "", "near": {}}
	var start := p.i
	if p.peek() == "omnis":
		np["det"] = "omnis"
		p.role(p.i, role + "·数量")
		p.i += 1
	while not p.at_end():
		var neg := false
		var k := p.i
		if p.peek() == "non":
			neg = true
			p.role(k, role + "·否定")
			p.i += 1
			if p.at_end():
				p.expect = "non 之后的材质或性质"
				return {}
			if not (p.ppos() in ["mat", "qual"]):
				p.err("non 之后必须是材质或性质", p.i)
				return {}
		if p.ppos() in ["mat", "qual"]:
			np["descs"].append({"w": p.peek(), "neg": neg})
			p.role(p.i, role + ("·配方" if role == "造物" else "·修饰"))
			p.i += 1
		else:
			break
	var hp := p.ppos()
	if hp == "kind" or hp == "pron":
		if hp == "pron" and (np["det"] != "" or not np["descs"].is_empty()):
			p.err("代词「%s」不能再被修饰" % p.peek(), p.i)
			return {}
		np["head"] = p.peek()
		p.role(p.i, role)
		p.i += 1
	elif np["descs"].is_empty():
		if p.at_end():
			p.expect = "名词或代词" if role != "造物" else "材质 / 性质 / 形体"
		else:
			p.err("这里需要一个名词（%s 是%s）" % [p.peek(), Lex.POS[p.ppos()]["zh"] if p.ppos() != "" else "?"], p.i)
		return {}
	else:
		# descriptors alone act as the head: "ferrum" = iron things
		p.role(p.i - 1, role + ("·配方" if role == "造物" else ""))
	# substance conflict check
	var mats := 0
	for d in np["descs"]:
		if Lex.pos_of(d["w"]) == "mat" and not d["neg"]:
			mats += 1
	if mats > 1:
		p.err("一个事物不可能同时是两种材质", start)
		return {}
	if p.peek() == "prope":
		p.role(p.i, "关系")
		p.i += 1
		if p.at_end():
			p.expect = "prope 之后的参照物"
			return {}
		var near := _np(p, "参照")
		if near.is_empty():
			return {}
		np["near"] = near
	return np


static func _pred_list(p: P) -> Array:
	var out: Array = []
	while true:
		if p.at_end():
			p.expect = "变化的结果（材质 / 性质 / 形体）"
			return out
		var neg := false
		if p.peek() == "non":
			neg = true
			p.role(p.i, "结果·去除")
			p.i += 1
			if p.at_end():
				p.expect = "要去除的性质"
				return out
			if p.ppos() != "qual":
				p.err("只能去除性质（non ardens），不能去除材质或形体", p.i)
				return out
		var wp := p.ppos()
		var w := p.peek()
		if wp == "mat" or wp == "qual" or wp == "kind":
			if w in ["res", "lucerna", "aqua", "funis"]:
				p.err("「%s」不能作为变化的结果" % w, p.i)
				return out
			out.append({"w": w, "neg": neg})
			p.role(p.i, "结果")
			p.i += 1
		else:
			p.err("in 之后需要材质、性质或形体", p.i)
			return out
		if p.peek() == "et":
			p.role(p.i, "并列")
			p.i += 1
			continue
		break
	var mats := 0
	var kinds := 0
	for d in out:
		if Lex.pos_of(d["w"]) == "mat":
			mats += 1
		if Lex.pos_of(d["w"]) == "kind":
			kinds += 1
	if mats > 1 or kinds > 1:
		p.err("不能同时变成两种材质或两种形体")
	return out


static func _validate(p: P, ast: Dictionary) -> void:
	var v: String = ast["verb"]
	var anchor: Dictionary = ast["anchor"]
	if ast["targets"].is_empty():
		p.expect = "目标"
		return
	match v:
		"muta":
			if ast["preds"].is_empty():
				p.expect = "in + 变化的结果"
			elif not anchor.is_empty():
				p.err("muta 不需要方位")
		"leva", "trahe", "iace":
			if not ast["preds"].is_empty():
				p.err("只有 muta 可以使用 in")
		"solve":
			if not ast["preds"].is_empty() or not anchor.is_empty():
				p.err("solve 只需要一个目标")
		"crea":
			if not ast["preds"].is_empty():
				p.err("crea 不使用 in：把材质和性质直接写在造物描述里")
			if ast["targets"].size() > 1:
				p.err("crea 一次只能创造一件物体")
			var np: Dictionary = ast["targets"][0]
			if np["det"] != "":
				p.err("不能凭空创造「所有」东西")
			if Lex.pos_of(np["head"]) == "pron":
				p.err("无法创造「%s」" % np["head"])
			if np["head"] in ["res", "lucerna", "funis"]:
				p.err("请指明具体形体（liber / arca / sphaera / cubus）")
			if not np["near"].is_empty():
				p.err("造物描述里不能用 prope")
			for d in np["descs"]:
				if d["neg"]:
					p.err("造物描述里不能用 non")
				if d["w"] == "aqua":
					p.err("水没有固定的形体，无法造出")
			if not anchor.is_empty() and anchor["prep"] == "ab":
				p.err("crea 只接受 ad 或 super")
