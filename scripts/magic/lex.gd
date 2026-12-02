class_name Lex
extends RefCounted
## The magic language: every word, its part of speech, and physical data.

const POS := {
	"verb": {"zh": "动词", "color": Color(0.96, 0.42, 0.38)},
	"det": {"zh": "限定词", "color": Color(0.70, 0.74, 0.84)},
	"neg": {"zh": "否定词", "color": Color(0.70, 0.74, 0.84)},
	"conj": {"zh": "连词", "color": Color(0.70, 0.74, 0.84)},
	"rel": {"zh": "关系词", "color": Color(0.70, 0.74, 0.84)},
	"into": {"zh": "结果词", "color": Color(0.70, 0.74, 0.84)},
	"loc": {"zh": "方位词", "color": Color(0.55, 0.80, 0.95)},
	"pron": {"zh": "代词", "color": Color(1.0, 0.84, 0.42)},
	"kind": {"zh": "形体", "color": Color(0.40, 0.88, 0.74)},
	"mat": {"zh": "材质", "color": Color(1.0, 0.64, 0.32)},
	"qual": {"zh": "性质", "color": Color(0.78, 0.60, 1.0)},
}

const POS_ORDER := ["verb", "pron", "kind", "mat", "qual", "det", "neg", "conj", "rel", "into", "loc"]

const WORDS := {
	# ---- verbs ----
	"leva": {"pos": "verb", "zh": "悬浮", "note": "解除目标的重量，使其缓缓升起并悬停。默认升高约 3.5 格；可接 super / ad / ab 指定悬停位置。物体悬停 8 秒，巫师 4 秒。", "ex": "leva liber"},
	"trahe": {"pos": "verb", "zh": "牵引", "note": "用平稳的魔力把目标送往某处，到达后恢复重力。默认牵引到施法者身边。", "ex": "trahe liber ad hic"},
	"iace": {"pos": "verb", "zh": "猛掷", "note": "瞬间把目标笔直地掷出。默认掷向光标。撞击力 = 质量 × 速度：越重越有力，但超过 25 后速度按比例下降。", "ex": "iace sphaera ad hostis"},
	"muta": {"pos": "verb", "zh": "变化", "note": "改变目标的材质、性质或形体：muta 目标 in 结果。结果可用 et 叠加，也可以用 non 去除某种性质。", "ex": "muta liber in ferrum"},
	"crea": {"pos": "verb", "zh": "创造", "note": "按描述凭空造物：crea [性质] [材质] [形体] [ad/super 位置]。默认是石质方块，出现在光标处。造物 30 秒后消散。", "ex": "crea lapis gelidus ad ego"},
	"solve": {"pos": "verb", "zh": "解咒", "note": "解除目标身上的一切魔法：悬浮、性质、被改变的材质与形体全部复原。凭空造出的物体会直接消散。", "ex": "solve ego"},
	# ---- function words ----
	"omnis": {"pos": "det", "zh": "所有", "note": "选中所有符合描述的事物。不加 omnis 时只选中离施法者最近的一个。描述性短语永远不会选中施法者自己。", "ex": "leva omnis liber"},
	"non": {"pos": "neg", "zh": "非", "note": "否定紧随其后的材质或性质：non ferrum = 不是铁的。在 in 之后表示去除：muta X in non ardens = 熄灭 X。", "ex": "trahe omnis non ferrum res"},
	"et": {"pos": "conj", "zh": "和", "note": "连接两组目标，或在 in 之后叠加多个结果。", "ex": "muta liber in lapis et gravis"},
	"prope": {"pos": "rel", "zh": "靠近", "note": "跟在名词短语之后：X prope Y = 靠近 Y 的 X（不含 Y 本身）。", "ex": "muta omnis res prope hostis in ardens"},
	"in": {"pos": "into", "zh": "成为", "note": "muta 专用，引出变化的结果。", "ex": "muta arca in lignum"},
	"ad": {"pos": "loc", "zh": "向", "note": "目的地：送往 / 掷向 / 悬停于 Y。对 crea 而言，在 Y 面向施法者的一侧造物。", "ex": "trahe arca ad hic"},
	"ab": {"pos": "loc", "zh": "离", "note": "源头：使目标远离 Y。", "ex": "iace hostis ab ego"},
	"super": {"pos": "loc", "zh": "之上", "note": "Y 的正上方。", "ex": "leva liber super arca"},
	# ---- pronouns ----
	"ego": {"pos": "pron", "zh": "我", "note": "施法者自己——这是指代自己的唯一方式。", "ex": "leva ego"},
	"hostis": {"pos": "pron", "zh": "对手", "note": "与你决斗的巫师。", "ex": "muta hostis in gravis"},
	"hic": {"pos": "pron", "zh": "此处", "note": "施法瞬间光标所指的物体；若光标下没有物体，则是那个位置本身。", "ex": "trahe liber ad hic"},
	# ---- kinds (shapes) ----
	"res": {"pos": "kind", "zh": "物", "note": "任何物体（不含巫师）。", "ex": "leva omnis res"},
	"liber": {"pos": "kind", "zh": "书", "note": "小而扁的书本。体积 1。", "ex": "leva liber"},
	"arca": {"pos": "kind", "zh": "箱", "note": "一格大小的箱子。体积 4。", "ex": "trahe arca ad hic"},
	"sphaera": {"pos": "kind", "zh": "球", "note": "会滚动的球。体积 1.5。", "ex": "iace sphaera ad hic"},
	"lucerna": {"pos": "kind", "zh": "灯", "note": "铁制长明灯，生来燃烧（炽热）。不能作为变化的结果。", "ex": "trahe lucerna ad hic"},
	"cubus": {"pos": "kind", "zh": "方块", "note": "规整的方块，造物的默认形体。体积 4。", "ex": "crea glacies cubus"},
	"rota": {"pos": "kind", "zh": "水轮", "note": "带辐条的轮子。体积 2。架在轮座上、身旁有流水时就会转动，带动闸门。可以造出来，也可以由别的东西变成。", "ex": "muta arca in rota"},
	"funis": {"pos": "kind", "zh": "绳", "note": "吊着重物或吊桥的绳索。极轻，木质，一烧就断。不能造出，也不能作为变化的结果。", "ex": "muta funis in ardens"},
	# ---- materials ----
	"charta": {"pos": "mat", "zh": "纸", "density": 1.0, "note": "密度 1。极易燃，约 2.5 秒烧尽。"},
	"lignum": {"pos": "mat", "zh": "木", "density": 2.0, "note": "密度 2。可燃，约 6 秒烧尽。"},
	"glacies": {"pos": "mat", "zh": "冰", "density": 3.0, "note": "密度 3。表面光滑。遇火即融，融水会熄灭周围燃烧的纸木。"},
	"lapis": {"pos": "mat", "zh": "石", "density": 8.0, "note": "密度 8。不燃，点燃只会炽热。被变成石头的巫师无法行动，但刀枪不入。"},
	"aqua": {"pos": "mat", "zh": "水", "density": 1.0, "note": "水没有固定的形体：搬不动、掷不走，也不能造出或变成。可以冻结成能行走的冰面；冻住的水仍然是水，遇火解冻。沉进水里的火会熄灭。", "ex": "muta aqua in gelidus"},
	"ferrum": {"pos": "mat", "zh": "铁", "density": 20.0, "note": "密度 20。不燃但会炽热；会被磁性吸引。铁质巫师免疫火焰。"},
	# ---- qualities ----
	"ardens": {"pos": "qual", "zh": "燃烧", "note": "纸与木燃烧殆尽并引燃接触物；铁与石变得炽热，持续引燃接触物；冰直接融化。与冻结互相抵消。巫师着火每秒受伤。"},
	"gelidus": {"pos": "qual", "zh": "冻结", "note": "被冻结的物体固定在原处——哪怕在半空。巫师被冻结时无法移动但仍可施法。与燃烧互相抵消。"},
	"magnes": {"pos": "qual", "zh": "磁性", "note": "持续吸引附近所有铁质事物（包括铁质巫师）。双方互相吸引，较轻者移动更多。"},
	"gravis": {"pos": "qual", "zh": "沉重", "note": "质量 ×4。与轻盈互相抵消。"},
	"levis": {"pos": "qual", "zh": "轻盈", "note": "质量 ×¼。轻盈的巫师跳得更高。与沉重互相抵消。"},
	"fluens": {"pos": "qual", "zh": "流动", "note": "只对水有意义：让一处死水流动起来，并带动与它相连的水。流水才能推动水轮。冻住的水不会流。", "ex": "muta aqua in fluens"},
}

const KIND_DATA := {
	"liber": {"size": Vector2(30, 12), "vol": 1.0},
	"arca": {"size": Vector2(40, 40), "vol": 4.0},
	"sphaera": {"size": Vector2(28, 28), "vol": 1.5},
	"lucerna": {"size": Vector2(18, 30), "vol": 1.0},
	"cubus": {"size": Vector2(40, 40), "vol": 4.0},
	"obex": {"size": Vector2(22, 120), "vol": 6.0},
	"simulacrum": {"size": Vector2(28, 52), "vol": 3.0},
	"funis": {"size": Vector2(6, 40), "vol": 0.2},
	"rota": {"size": Vector2(34, 34), "vol": 2.0},
	"unda": {"size": Vector2(40, 40), "vol": 4.0},
	"machina": {"size": Vector2(64, 64), "vol": 30.0},
}

const KIND_ZH := {"liber": "书", "arca": "箱子", "sphaera": "球", "lucerna": "灯", "cubus": "方块",
	"obex": "木栅", "simulacrum": "靶人", "funis": "绳子", "wizard": "巫师", "res": "物体", "rota": "水轮", "unda": "水面", "machina": "傀儡"}
const MAT_ZH := {"charta": "纸", "lignum": "木", "glacies": "冰", "lapis": "石", "ferrum": "铁", "caro": "血肉", "aqua": "水"}
const QUAL_ZH := {"ardens": "燃烧", "gelidus": "冻结", "magnes": "磁性", "gravis": "沉重", "levis": "轻盈", "fluens": "流动"}

const FORCE_CAP := 25.0       # motion spells move up to this mass at full speed
const IMMOVABLE := 60.0       # heavier than this: motion spells fail
const WIZ_DURATION := 4.0     # effects on wizards fade after this
const LEV_TIME := 8.0
const CONJURE_LIFE := 30.0
const NEAR_DIST := 120.0


static func pos_of(w: String) -> String:
	if WORDS.has(w):
		return WORDS[w]["pos"]
	return ""


static func color_of(w: String) -> Color:
	var p := pos_of(w)
	if p == "":
		return Color(0.9, 0.35, 0.35)
	return POS[p]["color"]


static func density(mat: String) -> float:
	if WORDS.has(mat) and WORDS[mat].has("density"):
		return WORDS[mat]["density"]
	return 1.0


static func flammable(mat: String) -> bool:
	return mat == "charta" or mat == "lignum"


static func edit_distance(a: String, b: String) -> int:
	var prev := []
	for j in b.length() + 1:
		prev.append(j)
	for i in range(1, a.length() + 1):
		var cur := [i]
		for j in range(1, b.length() + 1):
			var c := 0 if a[i - 1] == b[j - 1] else 1
			cur.append(mini(mini(prev[j] + 1, cur[j - 1] + 1), prev[j - 1] + c))
		prev = cur
	return prev[b.length()]


static func suggest(w: String, known) -> String:
	var best := ""
	var bd := 99
	for k in WORDS.keys():
		if known != null and not known.has(k):
			continue
		var d := edit_distance(w, k)
		if k.begins_with(w):
			d = 0
		if d < bd:
			bd = d
			best = k
	return best if bd <= 2 else ""
