class_name Levels
extends RefCounted
## Shared curriculum and objectives. TopdownLayouts supplies the 32x13 floor plans.
const PAL := {
	1: {"bg": Color(0.10, 0.11, 0.22), "accent": Color(0.55, 0.80, 1.0)},
	2: {"bg": Color(0.15, 0.11, 0.13), "accent": Color(1.0, 0.72, 0.40)},
	3: {"bg": Color(0.17, 0.08, 0.09), "accent": Color(1.0, 0.52, 0.30)},
	4: {"bg": Color(0.07, 0.12, 0.16), "accent": Color(1.0, 0.42, 0.52)},
	5: {"bg": Color(0.12, 0.08, 0.19), "accent": Color(0.82, 0.62, 1.0)},
	0: {"bg": Color(0.09, 0.07, 0.11), "accent": Color(1.0, 0.85, 0.5)},
}

const CHAPTERS := [
	{"name": "第一章 · 悬浮学", "prof": "奥蕾莉亚教授", "levels": ["l1", "l2", "l3"]},
	{"name": "第二章 · 炼金学", "prof": "费罗教授", "levels": ["l4", "l5", "l6", "d1"]},
	{"name": "第三章 · 元素学", "prof": "伊格娜提娅教授", "levels": ["l7", "l8", "l9", "d2"]},
	{"name": "第四章 · 磁学", "prof": "马格努斯教授", "levels": ["l10", "l11"]},
	{"name": "第五章 · 创造学", "prof": "院长维斯佩拉", "levels": ["l12", "d3"]},
]


static func order() -> Array:
	var out: Array = []
	for ch in CHAPTERS:
		out.append_array(ch["levels"])
	return out


static func chapter_of(id: String) -> int:
	for i in CHAPTERS.size():
		if id in CHAPTERS[i]["levels"]:
			return i + 1
	return 0


static func get_level(id: String) -> Dictionary:
	var all := _all()
	var lv: Dictionary = all.get(id, {})
	if lv.is_empty():
		return lv
	lv["id"] = id
	TopdownLayouts.apply(id, lv)
	var ch := chapter_of(id)
	if not lv.has("palette"):
		lv["palette"] = PAL[0] if lv.get("mode", "") == "duel" else PAL[ch]
	return lv


static func _all() -> Dictionary:
	return {
	"l1": {
		"title": "第一句咒语", "prof": "奥蕾莉亚教授",
		"cast_range": 460.0,
		"new_words": ["leva", "trahe", "liber", "ad", "hic"],
		"intro": [
			"欢迎来到魔咒学的第一课。魔法语言和其他语言一样：先说要做什么（动词），再说对谁做（名词）。",
			"在档案室里练习吧。「leva liber」让最近的书悬浮。「trahe liber ad hic」把书牵引到光标所指之处。",
			"打开研究界面，写好后用【记忆并装备】存入快捷槽。返回探索后选择咒印即可施法。",
			"选择施法落点，点击的位置就是 hic。把那本书送进上方书架前的金色归还区吧。",
		],
		"hints": ["记忆 trahe liber ad hic，然后点击书架前的金色归还区。", "也可以先把 leva liber 装备到另一槽，让书悬浮后再牵引。",
			"左侧书桌有讲义，东侧练习台可尝试 leva hic。走近后按 E。"],
		"objectives": [{"type": "zone", "zone": "Z", "kind": "liber", "count": 1, "text": "把书送到归还区"}],
		"seals": [{"check": "max_casts:1", "text": "一言即成：只用一句咒语"}, {"check": "used_verb:leva", "text": "浮空之艺：使用过 leva"}],
	},
	"l2": {
		"title": "高处的门", "prof": "奥蕾莉亚教授",
		"new_words": ["arca", "ego", "super"],
		"intro": [
			"出口在你够不着的高台上。今天你有三个新词：arca（箱）、ego（我）、super（之上）。",
			"名词决定了咒语作用于谁。同一个动词作用于箱子和作用于你自己，会得到完全不同的结果。",
			"想一想：你能用几种方式到达那扇门？",
		],
		"hints": ["箱子可以当台阶：trahe arca ad hic。", "或者让自己飘起来：leva ego。悬浮时仍可自由移动。", "super 指定「某物的正上方」：leva ego super arca。"],
		"objectives": [{"type": "reach", "text": "到达高台上的出口"}],
		"seals": [{"check": "no_target_kind:arca", "text": "不借外物：不对箱子施法"}, {"check": "no_target_ego", "text": "脚踏实地：不对自己施法"}],
	},
	"l3": {
		"title": "满地书海", "prof": "奥蕾莉亚教授",
		"new_words": ["omnis"],
		"intro": [
			"图书馆的书散落一地。逐本搬运太慢了——",
			"不加修饰的名词只指离你最近的那一个；在前面加上 omnis，就指所有符合描述的事物。",
			"把 5 本书全部送上书架。",
		],
		"hints": ["trahe omnis liber ad hic", "多个目标会在目的地自动排开。"],
		"objectives": [{"type": "zone", "zone": "Z", "kind": "liber", "count": 5, "text": "把 5 本书都放上书架"}],
		"seals": [{"check": "max_casts:1", "text": "万卷归位：只用一句咒语"}, {"check": "used_verb:leva", "text": "群书浮空：使用过 leva"}],
	},
	"l4": {
		"title": "压力机关", "prof": "费罗教授",
		"new_words": ["muta", "in", "lapis", "ferrum", "charta", "gravis", "et"],
		"plate": 15.0,
		"intro": [
			"炼金学研究的是「本质」。万物都有材质：纸（密度 1）、石（8）、铁（20）。质量 = 密度 × 体积。",
			"muta X in Y 把 X 变为 Y。注意同一个词的不同角色：「muta ferrum in lapis」中，前一个 ferrum 是在描述目标（铁质的东西），in 之后的 lapis 是结果。",
			"in 之后可以用 et 叠加多个结果。机关需要 15 的重量才能打开闸门——而你一离开它，闸门就会关上。",
		],
		"hints": ["纸书的质量只有 1。muta liber in ferrum 会让它变成 20。", "lapis 只有 8……但 gravis 能让质量 ×4。", "in 之后也可以写形体：muta liber in arca 会让书变成箱子大小（体积 4）。"],
		"objectives": [{"type": "reach", "text": "穿过闸门到达出口"}],
		"seals": [{"check": "used_pred:ferrum", "text": "铁之重：把东西变成铁"}, {"check": "used_word:et", "text": "双重变化：用 et 叠加结果"}, {"check": "used_pred_kind", "text": "改换形体：in 之后使用形体词"}],
	},
	"l5": {
		"title": "不动之箱", "prof": "费罗教授",
		"new_words": ["lignum", "levis"],
		"intro": [
			"移动类魔法的力量有限：质量 25 以内全速移动，越重越慢，超过 60 就完全推不动。",
			"一只 80 重的铁箱堵住了通道。你不能移动它——但你可以改变它。",
		],
		"hints": ["木头的密度只有 2：muta arca in lignum。", "levis 让质量变为 ¼。", "如果它变成一本书那么小呢？muta arca in liber"],
		"objectives": [{"type": "reach", "text": "穿过通道到达出口"}],
		"seals": [{"check": "used_pred_kind", "text": "化箱为书：改变它的形体"}, {"check": "used_pred:levis", "text": "举重若轻：使用 levis"}, {"check": "used_pred:lignum", "text": "点铁成木：把它变成木头"}],
	},
	"l6": {
		"title": "决斗预备：靶场", "prof": "费罗教授",
		"new_words": ["iace", "ab", "sphaera", "hostis"],
		"intro": [
			"下周你将第一次参加决斗。决斗中最直接的武器是 iace——把东西笔直地掷出去。",
			"撞击力 = 质量 × 速度。木靶需要 600，铁靶需要 9000。纸书飞得快却太轻；太重的东西又飞不快——质量 25 时最理想。",
			"ab 表示「远离」：iace X ab Y 会把 X 从 Y 处弹开。hostis 指你的对手，决斗时会用到。",
		],
		"hints": ["iace liber ad hic（点击靶子）", "石球质量 12（修饰词放在名词前）：iace lapis sphaera ad hic", "或者先把书变重：muta liber in ferrum"],
		"objectives": [{"type": "destroy", "kind": "simulacrum", "text": "击碎所有靶人"}],
		"seals": [{"check": "max_casts:3", "text": "百步穿杨：三句咒语以内"}, {"check": "used_word:omnis", "text": "齐射：用 omnis 同时掷出多件"}],
	},
	"d1": {
		"title": "学徒决斗：皮普", "mode": "duel", "enemy_name": "学徒皮普", "ai_tier": 1,
		"new_words": [],
		"intro": [
			"决斗规则：把对手的生命打到 0。你们使用的是同一套魔法语言——留意皮普念出的咒语，那也是在教你。",
			"每句咒语都需要吟唱，词越多吟唱越久；吟唱时受到较重伤害会被打断。书写咒语时时间放缓。",
			"研究时把咒语存入记忆槽，探索时选择相应咒印施法。",
		],
		"hints": ["iace sphaera ad hostis", "muta hostis in gravis 会让对手变慢", "被掷来的东西可以用 iace X ab ego 弹开"],
		"objectives": [{"type": "defeat", "text": "击败学徒皮普"}],
		"seals": [{"check": "hp_above:50", "text": "游刃有余：生命高于 50 获胜"}, {"check": "used_pred_on_foe", "text": "变化之术：对对手使用 muta"}],
		"spawn_pool": [["liber", "charta"], ["sphaera", "lapis"], ["arca", "lignum"], ["sphaera", "lignum"]],
	},
	"l7": {
		"title": "冰与木", "prof": "伊格娜提娅教授",
		"new_words": ["ardens", "gelidus", "glacies", "lucerna"],
		"intro": [
			"元素有它们自己的规律。纸和木会燃烧殆尽，并点燃接触到的东西；铁和石只会炽热，却能一直引燃别的东西；冰遇火即融。",
			"gelidus（冻结）会把东西牢牢固定在原地，并与火焰相互抵消。",
			"通道被木栅和冰块封死了。火——无论从哪里来——都能解决问题。",
		],
		"hints": ["muta hic in ardens（点击木栅）", "长明灯本身就在燃烧：trahe lucerna ad hic", "muta omnis glacies in ardens", "一本燃烧的书也可以当火把。"],
		"objectives": [{"type": "reach", "text": "清出通道到达出口"}],
		"seals": [{"check": "untargeted_destroy:obex", "text": "借火：不直接对木栅施法而将其烧毁"}, {"check": "max_casts:2", "text": "两言破障：两句咒语以内"}],
	},
	"l8": {
		"title": "冰桥", "prof": "伊格娜提娅教授",
		"new_words": ["res"],
		"intro": [
			"冻结的东西不受重力影响——哪怕它正悬在半空。",
			"res 指任何物体（不含巫师）。面前是一道深渊，掉下去会回到起点。",
		],
		"hints": ["leva arca ad hic 让箱子悬停在深渊上方，然后 muta arca in gelidus。", "两块冻结的「踏脚石」就够了。", "当然，也许你可以直接飞过去……"],
		"objectives": [{"type": "reach", "text": "跨越深渊"}],
		"seals": [{"check": "no_target_ego", "text": "冰桥：不对自己施法而跨越"}, {"check": "used_pred:gelidus", "text": "凝空：使用 gelidus"}],
	},
	"l9": {
		"title": "悬锤", "prof": "伊格娜提娅教授",
		"new_words": ["prope"],
		"plate": 40.0,
		"intro": [
			"一只铁箱被麻绳吊在竖井上方，竖井底部是一块需要 40 重量的机关。",
			"prope 表示「靠近」：omnis res prope hic 指光标附近的所有东西。",
			"条条大路通罗马。",
		],
		"hints": ["绳子是木质的。", "muta hic in ardens（点击绳子）", "或者把别的东西变重，送进竖井：muta arca in ferrum"],
		"objectives": [{"type": "reach", "text": "打开闸门到达出口"}],
		"seals": [{"check": "untargeted_destroy:funis", "text": "引火断绳：不直接对绳子施法而将其烧断"}, {"check": "no_destroy:funis", "text": "另辟蹊径：不烧断绳子"}],
	},
	"d2": {
		"title": "烈焰之徒：恩珀", "mode": "duel", "enemy_name": "火系学徒恩珀", "ai_tier": 2,
		"new_words": [],
		"intro": [
			"恩珀擅长火焰。记住规律：铁与石免疫燃烧，冻结与燃烧相互抵消，融冰会浇灭火焰。",
			"场上的书与木箱既是燃料，也是武器。",
		],
		"hints": ["着火时：muta ego in non ardens，或 muta ego in gelidus", "muta ego in ferrum 让你暂时免疫火焰", "恩珀身边有书吗？muta omnis res prope hostis in ardens"],
		"objectives": [{"type": "defeat", "text": "击败恩珀"}],
		"seals": [{"check": "hp_above:50", "text": "不惧烈焰：生命高于 50 获胜"}, {"check": "used_word:prope", "text": "围火：使用 prope"}],
		"spawn_pool": [["liber", "charta"], ["arca", "lignum"], ["sphaera", "lapis"], ["arca", "glacies"]],
	},
	"l10": {
		"title": "分拣", "prof": "马格努斯教授",
		"new_words": ["magnes", "non"],
		"intro": [
			"磁性会吸引附近一切铁质的东西——包括被变成铁的巫师。双方互相吸引，较轻的一方移动得更多。",
			"non 否定紧随其后的词：non ferrum sphaera = 不是铁的球（修饰词总在名词之前）。",
			"把铁球送进左边的金框，把其余所有球送进右边的蓝框。",
		],
		"hints": ["trahe omnis ferrum ad hic", "trahe omnis non ferrum sphaera ad hic", "或者在左框里放一个磁铁：muta hic in magnes"],
		"objectives": [
			{"type": "zone", "zone": "Z", "kind": "sphaera", "mat": "ferrum", "count": 3, "text": "3 个铁球进入金框"},
			{"type": "zone", "zone": "Y", "kind": "sphaera", "mat": "!ferrum", "count": 4, "text": "4 个非铁球进入蓝框"},
		],
		"seals": [{"check": "max_casts:2", "text": "分门别类：两句咒语以内"}, {"check": "used_pred:magnes", "text": "磁石引铁：使用 magnes"}],
	},
	"l11": {
		"title": "磁之阶梯", "prof": "马格努斯教授",
		"new_words": [],
		"ban": ["leva", "trahe"],
		"intro": [
			"这间教室布有反飞行结界：leva 与 trahe 在此失效。",
			"高台边缘嵌着一块铁锭。你自己也可以成为铁——或者成为磁石。",
		],
		"hints": ["muta ego in ferrum，然后 muta hic in magnes（点击铁锭）", "也可以反过来：muta ego in magnes……但你得先离铁锭足够近。跳起来！", "轻盈的巫师跳得更高，再加一个箱子当垫脚？"],
		"objectives": [{"type": "reach", "text": "登上高台到达出口"}],
		"seals": [{"check": "used_pred:magnes", "text": "磁力升降：使用 magnes"}, {"check": "no_word:magnes", "text": "不假磁力：不使用 magnes"}],
	},
	"l12": {
		"title": "无中生有", "prof": "院长维斯佩拉",
		"new_words": ["crea", "cubus", "solve"],
		"ban": ["leva", "trahe"],
		"legend": {"1": {"kind": "cubus", "material": "lapis", "anchored": true, "conjured": true, "permanent": true}},
		"intro": [
			"创造是最高阶的魔法。crea 后面跟的不是目标，而是「配方」：同样的 ferrum，在 crea 之后描述的是要造出的东西。",
			"crea lapis gelidus ad hic——在光标处造一块冻结的石方块（冻结 = 悬空不落）。造物 30 秒后消散。",
			"solve 解除一切魔法，被创造之物会直接消散。出口被一道魔法造出的石墙封住了。",
		],
		"hints": ["crea lapis gelidus ad hic，一级一级搭台阶。", "solve hic（点击石墙）", "既然不能飞，那……把自己扔过去？iace ego ad hic"],
		"objectives": [{"type": "reach", "text": "到达出口"}],
		"seals": [{"check": "max_casts:3", "text": "言出法随：三句咒语以内"}, {"check": "target_ego", "text": "以身为矢：把自己掷过去"}, {"check": "no_word:solve", "text": "旁门左道：不使用 solve 打开石墙"}],
	},
	"d3": {
		"title": "毕业决斗：维克丝", "mode": "duel", "enemy_name": "首席生维克丝", "ai_tier": 3,
		"new_words": [],
		"intro": [
			"最后的考验。维克丝是学院最出色的学生，她精通磁力与造物。",
			"没有固定的套路能赢下她——观察、组合、创造。",
		],
		"hints": ["crea lapis gelidus ad ego 可以造一面盾", "solve ego 解除身上的一切负面效果", "muta hostis in ferrum 之后……场上有很多铁球"],
		"objectives": [{"type": "defeat", "text": "击败维克丝"}],
		"seals": [{"check": "hp_above:50", "text": "首席之名：生命高于 50 获胜"}, {"check": "used_verb:crea", "text": "造物主：在决斗中使用 crea"}],
		"spawn_pool": [["sphaera", "ferrum"], ["liber", "charta"], ["arca", "lignum"], ["sphaera", "lapis"]],
	},
	"lab": {
		"title": "魔法实验室", "mode": "lab", "enemy_name": "训练假人",
		"palette": {"bg": Color(0.08, 0.12, 0.13), "accent": Color(0.5, 1.0, 0.8)},
		"new_words": [],
		"intro": [],
		"hints": ["这里没有目标，只有规律。用右侧按钮召唤物体，用你学会的所有词自由实验。", "训练假人不会还手——试试你的决斗咒语。"],
		"objectives": [],
		"seals": [],
	},
	}
