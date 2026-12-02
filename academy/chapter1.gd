extends Node3D
## 第一章 · 旧水工库。学院东翼外的八间水工房、连接它们的廊道、闸门与吊桥。
## 规则仍由各房间的规则平面执行；这里只提供数据、开放条件、廊道和叙事。
const X0 := 44.0
const ORDER := ["w0","w1","w2","w6","w3","w4","w5","w7"]
const TITLE := "第一章 · 旧水工库"
const NOTE := "洛恩的笔记"
const FRONTS := [0.0,-11.0,-22.0,-33.0]
const GAP := Rect2(42,-17,4,3)
const ROPE := Vector2(44,-18.3)
const WORDS := ["aqua","rota","funis","fluens"]

const OPENING := [
	"毕业后的第三天，维斯佩拉院长把洛恩叫到东翼尽头一扇他从没见开过的门前。",
	"“学院脚下有一座旧水工库，比这栋楼还老。上个月它自己停了，温室的水跟着断了。”",
	"“教授们各有各的课要上。你没有。”她把钥匙放进洛恩爪子里，“去看看它为什么停了。别把自己弄湿。”",
]
const INTRO := {
	"w0": ["一间磨坊间。池水纹丝不动，水轮歪在轮座上，后面的闸门锈在原处。", "水是死的。洛恩把学过的词挨个默念了一遍：没有哪一个能让水自己流起来。", "他还不会水工们给水起的名字。这不是现在要解开的课题；先调查温室与水工库，带着新词回来。"],
	"w1": ["温室的蓄水池横在屋子中间，对岸是管理员的记录台。", "笔记：aqua，水。它算不上“物”——搬不动，掷不走。但它会结冰。", "冻住的水仍然是水。想只挑还没冻上的那一格，得把话说得更细。"],
	"w2": ["水道被一道冰坝拦腰截断。下游的水轮一动不动，闸门因此紧闭。", "笔记：rota，水轮。架在轮座上、身旁有流水，它才肯转；它一转，闸就开。", "所以该对付的不是闸门，是上游那块冰。"],
	"w3": ["这一间的水流得很欢，轮座上却是空的。", "屋角的冰里冻着一只备用的水轮；手边还有一只木箱。", "笔记：rota 是个形体。别的东西，也许可以变成它。"],
	"w4": ["一道深沟。吊桥被一根绳子高高拽着，绳子系在对岸。", "笔记：funis，绳。很轻，木质的，经不起火。", "绳子断了，桥就落下来。"],
	"w5": ["水库的主闸。开闸的秤盘立在池心的小岛上，要压够六十的分量。", "岸上有书、石箱、铁球。哪一样单独都不够重。", "搬过去的东西可以再变；现成的东西也可以凑。"],
	"w6": ["旧库房。一只铁箱吊在秤盘上方，一截水道冻着，两样机关锁着同一道门。", "笔记：一句话里可以有两组目标。"],
	"w7": ["水工库的心脏。水沿北墙奔流，推着一只钉死在轮座上的水轮。", "水轮连着一尊铁傀儡。它转过头来——它并不念咒，它只是开始朝洛恩扔石头。", "笔记：它的外壳靠水轮运转。水停，它就停；它停下的时候，才砸得动。"],
}
const AFTER := {
	"w1": ["冰面在身后慢慢化开。洛恩把记录台上的水位册翻了翻：整整一个月，一滴水也没进来。"],
	"w2": ["水轮吱呀一声转了起来，闸门抬起。原来这座水工库不是坏了——是被冻住了。"],
	"w3": ["轮座咬住了水轮。洛恩在笔记上添了一行：缺什么，就把手边的东西说成什么。"],
	"w4": ["吊桥轰然落下。对岸的灰尘里有一串新鲜的、方方正正的脚印。那不是人的脚。"],
	"w5": ["主闸开了。水声从更深处传来，夹着一种有节奏的、沉重的撞击声。"],
	"w6": ["库房深处的架子上，只剩一本水工日志。最后一页写着：“傀儡近来不听话，总把水道冻上。”"],
	"w7": ["傀儡的外壳一片片剥落，露出里面一枚还在转的符文。洛恩凑近去读——",
		"fluens。流动。水工们刻给它的最后一个词，它却从来没学会用。",
		"洛恩把这个词抄进笔记。东翼那间磨坊里的死水，他想，现在可以回去看看了。"],
	"w0": ["死水动了。水轮转过半圈，锈住的闸门在一阵呻吟里抬了起来。",
		"门后不是房间，是一道向下的石阶，潮气从底下涌上来，带着海的味道。",
		"维斯佩拉院长不知什么时候站在了他身后。“我就猜它通着什么地方。”她说，“学院的地图上没有这道门。”",
		"“那么，”洛恩合上笔记，“地图该重画了。”",
		"第一章 · 旧水工库 完"],
}
const BRIDGE := ["绳子烧断，吊桥砸在水道上。从这里回入口，不必再绕东侧的长廊了。"]

var academy: Node3D
var gates: Array = []
var deck: Node3D
var rope
var rope_view: Node3D
var rope_pick: Area3D
var bridge_down := false

static func rooms() -> Array:
	var out: Array=[]
	for i in ORDER.size():
		var id: String=ORDER[i]
		var front: float=FRONTS[i/2]
		out.append({"id":id,"origin":Vector3(X0-18.0 if i%2==0 else X0+2.0,0,front-6.5),"front":front,"row":100+i/2,"index":-1,"width":16.0,"depth":6.5,"chapter":1})
	return out

static func hall_regions() -> Array[Rect2]:
	var regions: Array[Rect2]=[]
	for rect in [Rect2(18,0,8,3),Rect2(26,0,36,3),Rect2(26,-11,40,3),Rect2(26,-22,40,3),Rect2(26,-33,36,3),
			Rect2(42,-14,4,17),Rect2(42,-33,4,16),Rect2(62,-19,4,8)]:
		regions.append(Rect2(rect.position*80.0,rect.size*80.0))
	return regions

static func unlocked(id: String) -> bool:
	if not Game.is_done("d3"):return false
	match id:
		"w2":return Game.is_done("w1")
		"w3","w4":return Game.is_done("w2")
		"w5","w6":return Game.is_done("w3") and Game.is_done("w4")
		"w7":return Game.is_done("w5")
	return true

static func level(id: String) -> Dictionary:
	var cells: Array=[]
	for y in 13:
		var row: Array[String]=[]
		for x in 32:row.append("#" if x==0 or x==31 or y==0 or y==12 else ".")
		cells.append(row)
	var lv:={"id":id,"chapter":true,"prof":NOTE,"palette":Levels.PAL[4],"intro":INTRO.get(id,[])}
	match id:
		"w0":
			lv.merge({"title":"死水磨坊","objectives":[{"type":"reach","text":"让磨坊的闸门打开"}],
				"hints":["水是死的：没有进水口，冻它、烧它都不会让它流。","需要一个让水流动起来的词。水工库深处也许有。","muta aqua in fluens"],
				"seals":[{"check":"max_casts:1","text":"一言活水：一句咒语开闸"}]})
			_fill(cells,Rect2i(5,3,2,7),"a")
			_partition(cells,22,5,3,"G")
			_place(cells,{Vector2i(7,6):"V",Vector2i(14,10):"P",Vector2i(27,6):"E"})
		"w1":
			lv.merge({"title":"温室蓄水池","new_words":["aqua"],"objectives":[{"type":"reach","text":"到对岸的记录台"}],
				"hints":["muta hic in gelidus（指着岸边的一格水）","冻住的水也是水。只挑没冻的：muta non gelidus aqua in gelidus","一次冻一片：muta omnis aqua prope ego in gelidus"],
				"seals":[{"check":"no_target_ego","text":"脚踏实地：不对自己施法"},{"check":"max_casts:4","text":"惜字如金：四句咒语以内"}]})
			_fill(cells,Rect2i(13,1,4,11),"a")
			_place(cells,{Vector2i(6,7):"P",Vector2i(8,4):"b",Vector2i(27,6):"E"})
		"w2":
			lv.merge({"title":"冰封的水道","new_words":["rota"],"objectives":[{"type":"reach","text":"让水轮转起来，穿过闸门"}],
				"hints":["冰与火相消：muta omnis gelidus in ardens","长明灯也能化冰：trahe lucerna super hic（指着冰）","水轮不必碰。上游的水通了，它自己会转。"],
				"seals":[{"check":"no_word:ardens","text":"借灯化冰：不说 ardens"},{"check":"max_casts:1","text":"一言开闸"}]})
			_fill(cells,Rect2i(5,1,2,11),"a")
			_partition(cells,22,5,3,"G")
			_place(cells,{Vector2i(5,1):"A",Vector2i(6,1):"A",Vector2i(5,3):"i",Vector2i(6,3):"i",Vector2i(7,8):"V",
				Vector2i(10,4):"L",Vector2i(9,9):"b",Vector2i(14,9):"P",Vector2i(27,6):"E"})
		"w3":
			lv.merge({"title":"空着的轮座","objectives":[{"type":"reach","text":"给轮座配上水轮，穿过闸门"}],
				"hints":["把箱子变成水轮：muta arca in rota，再 trahe rota ad hic（指着轮座）","冰里那只：muta rota in ardens 化开它，再牵过来","凭空造一只也行，只是撑不了多久：crea rota ad hic"],
				"seals":[{"check":"no_word:crea","text":"经久耐用：不使用 crea"},{"check":"max_casts:2","text":"两言修闸"}]})
			_fill(cells,Rect2i(5,1,2,11),"a")
			_partition(cells,22,5,3,"G")
			_place(cells,{Vector2i(5,1):"A",Vector2i(6,1):"A",Vector2i(7,6):"O",Vector2i(18,2):"v",Vector2i(12,8):"c",
				Vector2i(10,4):"b",Vector2i(16,9):"s",Vector2i(14,10):"P",Vector2i(27,6):"E"})
		"w4":
			lv.merge({"title":"悬着的吊桥","new_words":["funis"],"cast_range":420.0,"objectives":[{"type":"reach","text":"放下吊桥，到对岸去"}],
				"hints":["muta funis in ardens","火不一定要亲口说：把灯送到绳子旁边","绳子在对岸，离得太远就够不着，先走到沟边。"],
				"seals":[{"check":"untargeted_destroy:funis","text":"借火断绳：不直接对绳子施法"},{"check":"no_target_ego","text":"脚踏实地：不对自己施法"}]})
			_fill(cells,Rect2i(13,1,5,11),"~")
			_fill(cells,Rect2i(13,5,5,3),"=")
			_place(cells,{Vector2i(19,6):"t",Vector2i(9,4):"L",Vector2i(8,8):"b",Vector2i(6,7):"P",Vector2i(27,6):"E"})
		"w5":
			lv.merge({"title":"池心的秤","plate":60.0,"objectives":[{"type":"reach","text":"压住池心的秤盘，穿过主闸"}],
				"hints":["先送过去，再变重：trahe liber ad hic，然后 muta liber in ferrum et gravis","石箱加铁球，刚好够：一样一样牵到秤盘上","太重的东西牵不动。顺序很要紧。"],
				"seals":[{"check":"no_word:muta","text":"原物奉还：不改变任何东西"},{"check":"max_casts:2","text":"两言压秤"}]})
			_fill(cells,Rect2i(8,2,10,9),"a")
			_fill(cells,Rect2i(12,5,2,3),".")
			_fill(cells,Rect2i(12,6,2,1),"_")
			_partition(cells,23,5,3,"G")
			_place(cells,{Vector2i(4,4):"b",Vector2i(4,9):"k",Vector2i(6,10):"o",Vector2i(3,6):"c",Vector2i(5,7):"P",Vector2i(28,6):"E"})
		"w6":
			lv.merge({"title":"旧库房","objectives":[{"type":"reach","text":"同时解开两道机关"}],
				"hints":["绳子吊着的铁箱落下来，就压住了秤盘。","冰坝化了，水轮就转。","两组目标可以写进一句话：muta omnis gelidus et funis in ardens"],
				"seals":[{"check":"max_casts:1","text":"一言两得：一句咒语解开两道机关"},{"check":"no_destroy:funis","text":"留绳：不烧断绳子"}]})
			_fill(cells,Rect2i(5,1,2,11),"a")
			_partition(cells,23,5,3,"G")
			_place(cells,{Vector2i(5,1):"A",Vector2i(6,1):"A",Vector2i(5,3):"i",Vector2i(6,3):"i",Vector2i(7,8):"V",
				Vector2i(16,6):"R",Vector2i(11,3):"s",Vector2i(10,9):"b",Vector2i(12,10):"P",Vector2i(28,6):"E"})
		"w7":
			lv.merge({"title":"水工傀儡","boss":true,"danger":true,"objectives":[{"type":"destroy","kind":"machina","text":"让水工傀儡停下来"}],
				"hints":["水停，它就停：把上游的水冻住一格。","它停下时才砸得动：iace sphaera ad hic（指着它），石球或更重的才够力。","它每挨一下就喷一次蒸汽，把冰全化掉。再冻一次。","它扔来的石头一落地就碎，别指望捡。屋里的石球够用；不够，还可以自己造。"],
				"seals":[{"check":"hp_above:60","text":"毫发少损：生命高于 60"},{"check":"max_casts:8","text":"干净利落：八句咒语以内"}]})
			_fill(cells,Rect2i(3,2,26,1),"a")
			_place(cells,{Vector2i(3,2):"A",Vector2i(24,3):"V",Vector2i(24,7):"B",Vector2i(12,4):"c",Vector2i(12,10):"c",
				Vector2i(18,9):"c",Vector2i(6,5):"s",Vector2i(6,9):"s",Vector2i(8,5):"s",Vector2i(7,3):"s",Vector2i(7,11):"s",Vector2i(4,7):"P"})
	var rows: Array[String]=[]
	for row in cells:rows.append("".join(row))
	lv.rows=rows
	return lv

static func _fill(cells: Array, rect: Rect2i, mark: String) -> void:
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):cells[y][x]=mark

static func _place(cells: Array, items: Dictionary) -> void:
	for cell: Vector2i in items:cells[cell.y][cell.x]=items[cell]

static func _partition(cells: Array, x: int, start: int, extent: int, mark: String) -> void:
	_fill(cells,Rect2i(x,1,1,11),"#")
	_fill(cells,Rect2i(x,start,1,extent),mark)

# ------------------------------------------------------------------ corridors
func setup(root: Node3D) -> void:
	academy=root
	name="Chapter1"
	_envelope()
	var bank=academy.bank
	var hall=academy.hall
	hall.level["cast_range"]=330.0
	var stone:=StandardMaterial3D.new()
	stone.albedo_color=Color(.20,.19,.21);stone.roughness=1.0
	# Bedrock under the whole block, and solid rock in the strips between chambers.
	_box(Vector3(42,-1.62,-18.5),Vector3(48,.1,43),stone)
	for front in FRONTS.slice(1):
		for x in [34.0,54.0]:_box(Vector3(x,1.2,front+3.75),Vector3(16,2.4,1.5),stone)
	for front in FRONTS:
		for x in [X0-18.0,X0+18.0 if front in [0.0,-33.0] else X0+22.0]:
			# Row A's west end is the mouth of the passage from the academy.
			if not (front==0.0 and x<X0):_wall("FullWall2",Vector3(x,0,front+1.5),PI/2,Vector3(1.5,1,1))
		for x in range(28,62,4):
			if x!=44:_wall("SouthWall4",Vector3(x,0,front+3),0,Vector3.ONE)
		if front<0.0:
			for x in [X0-2.0,X0+2.0]:_wall("FullWall2",Vector3(x,0,front+3.75),PI/2,Vector3(.75,1,1))
	_wall("SouthWall4",Vector3(X0,0,3),0,Vector3.ONE)
	_wall("FullWall4",Vector3(X0,0,-33),0,Vector3.ONE)
	# East wing passage out of the academy, and the long east gallery.
	for x in [20.0,24.0]:
		_wall("FullWall4",Vector3(x,0,0),0,Vector3.ONE)
		_wall("SouthWall4",Vector3(x,0,3),0,Vector3.ONE)
	for z in [-10.0,-14.0,-18.0]:_wall("FullWall4",Vector3(66,0,z),PI/2,Vector3.ONE)
	_wall("FullWall2",Vector3(66,0,-21),PI/2,Vector3.ONE)
	_wall("FullWall4",Vector3(64,0,-22),0,Vector3.ONE)
	_wall("SouthWall4",Vector3(64,0,-8),0,Vector3.ONE)
	_wall("FullWall2",Vector3(62,0,-18.25),PI/2,Vector3(.75,1,1))
	for room in rooms():
		var desc: Dictionary=academy.descriptors[room.id]
		var frame: Node3D=bank.instance("modules","DoorFrame");add_child(frame)
		frame.position=desc.origin+Vector3((float(desc.entry_column)+.5)*.5,0,6.5);frame.scale.x=.83
		var seal: Node3D=bank.instance("props","Gate");add_child(seal);seal.position=frame.position;seal.scale=Vector3(.9,1,.75)
		academy.sealed_doors[desc.id]=seal
		_lamp(frame.position+Vector3(0,2,.7),Color(.55,.85,.9),1.2,3.0)
	for point in [Vector3(22,2.2,1.5),Vector3(X0,2.4,-4),Vector3(X0,2.4,-9.5),Vector3(X0,2.4,-20.5),Vector3(X0,2.4,-27),Vector3(64,2.4,-15)]:
		_lamp(point,Color(1,.7,.42),1.5,6.0)
	# Sealed ways. Each opens for good once its condition holds.
	_gate(Rect2(17.7,0,.6,3),true,func():return Game.is_done("d3"))
	_gate(Rect2(42,-5.2,4,.6),false,func():return Game.is_done("w1"))
	_gate(Rect2(62,-12.6,4,.6),false,func():return Game.is_done("w2"))
	_gate(Rect2(42,-26.3,4,.6),false,func():return Game.is_done("w3") and Game.is_done("w4"))
	# The channel that cuts the spine, and the drawbridge held up from the far side.
	var water:=StandardMaterial3D.new()
	water.albedo_color=Color(.10,.34,.46,.82);water.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;water.roughness=.1
	_box(Vector3(GAP.get_center().x,-.25,GAP.get_center().y),Vector3(GAP.size.x,.4,GAP.size.y),water)
	_box(Vector3(GAP.get_center().x,-.5,GAP.get_center().y),Vector3(GAP.size.x,.1,GAP.size.y),stone)
	deck=Node3D.new();add_child(deck);deck.position=Vector3(GAP.get_center().x,.04,GAP.end.y)
	var wood: Material=bank.material_for("lignum")
	for i in 8:
		var plank:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=Vector3(.46,.07,GAP.size.y+.2)
		plank.mesh=mesh;plank.material_override=wood;plank.position=Vector3(-1.75+i*.5,0,-(GAP.size.y+.2)/2);deck.add_child(plank)
	deck.rotation.x=deg_to_rad(72)
	if academy.story_seen.has("c1_bridge"):_drop_bridge(true)
	else:
		rope=hall.spawn_object("funis","lignum",ROPE*80.0,{"anchored":true,"height":82.0})
		rope_view=bank.instance("props","Rope");add_child(rope_view)
		rope_view.position=Vector3(ROPE.x,82.0/80.0,ROPE.y);rope_view.scale=Vector3(.6,.9,.6)
		var area:=Area3D.new();area.collision_layer=2;area.collision_mask=0;area.set_meta("entity",rope);rope_view.add_child(area);rope_pick=area
		var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.5,1.6,.5);shape.shape=box;shape.position.y=-.4;area.add_child(shape)

func _wall(module: String, point: Vector3, angle: float, size_: Vector3) -> void:
	var part: Node3D=preload("res://academy/waterworks_view.gd").wall(module)
	add_child(part);part.position=point;part.rotation.y=angle;part.scale=size_
	for mesh in part.find_children("*","MeshInstance3D",true,false):academy.hall_occluders.append(mesh)

func _envelope() -> void:
	var architecture=preload("res://academy/waterworks_view.gd")
	# The east gallery projects beyond the main block; leave the academy approach open.
	var outline: Array[Vector2]=[Vector2(26,0),Vector2(26,-39.5),Vector2(62,-39.5),Vector2(62,-22),Vector2(66,-22),Vector2(66,-8),Vector2(62,-8),Vector2(62,3),Vector2(26,3)]
	for i in outline.size()-1:
		var a: Vector2=outline[i];var b: Vector2=outline[i+1];var length_: float=a.distance_to(b)
		var count: int=ceili(length_/4);var angle: float=PI/2 if is_equal_approx(a.x,b.x) else 0.0
		for j in count:
			var c: Vector2=a.lerp(b,(j+.5)/count)
			var eave: Node3D=architecture.architecture("PumpEave4");add_child(eave)
			eave.position=Vector3(c.x,3.55,c.y);eave.rotation.y=angle;eave.scale.x=length_/count/4
			var foot: Vector2=a.lerp(b,float(j)/count)
			var pier: Node3D=architecture.architecture("PumpButtress");add_child(pier)
			pier.position=Vector3(foot.x,0,foot.y);pier.rotation.y=angle
	# North end wall seals the rear of both chambers; side shells form other exterior faces.
	_wall("FullWall4",Vector3(44,0,-39.7),0,Vector3(9,1,1))

func _box(point: Vector3, size_: Vector3, material: Material) -> void:
	var item:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=size_
	item.mesh=mesh;item.material_override=material;item.position=point;add_child(item)

func _lamp(point: Vector3, color: Color, energy: float, reach: float) -> void:
	var light:=OmniLight3D.new();add_child(light);light.position=point
	light.light_color=color;light.light_energy=energy;light.omni_range=reach;light.shadow_enabled=false

func _gate(rect: Rect2, turned: bool, condition: Callable) -> void:
	var body:=StaticBody2D.new();body.collision_layer=1;academy.hall.obj_layer.add_child(body)
	var shape: CollisionShape2D=academy.hall._add_rect(body,Rect2(rect.position*80.0,rect.size*80.0))
	var visual: Node3D=academy.bank.instance("props","Gate");add_child(visual)
	visual.position=Vector3(rect.get_center().x,0,rect.get_center().y)
	visual.rotation.y=PI/2 if turned else 0.0
	visual.scale=Vector3(maxf(rect.size.x,rect.size.y)/1.5,1,1)
	gates.append({"shape":shape,"visual":visual,"condition":condition,"open":0.0})

func _drop_bridge(instant:=false) -> void:
	bridge_down=true
	academy.story_seen["c1_bridge"]=true
	academy.hall.floor_regions.append(Rect2(GAP.position*80.0,GAP.size*80.0))
	if is_instance_valid(rope_view):rope_view.queue_free()
	if instant:deck.rotation.x=0.0
	else:
		create_tween().tween_property(deck,"rotation:x",0.0,.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		Sfx.play("gate")
		academy.save_delay=.5
		if not academy.scripted:academy.ui.show_dialogue("",BRIDGE)

func _process(delta: float) -> void:
	if academy==null:return
	for gate in gates:
		var open: bool=gate.condition.call()
		gate.open=move_toward(gate.open,1.0 if open else 0.0,delta*1.5)
		gate.visual.position.y=2.6*gate.open
		gate.visual.visible=gate.open<.98
		if gate.shape.disabled!=open:gate.shape.set_deferred("disabled",open)
	if not bridge_down and not (is_instance_valid(rope) and rope.alive):_drop_bridge()
	if is_instance_valid(rope_view) and is_instance_valid(rope):
		rope_pick.collision_layer=2 if academy.state==null else 0

# ------------------------------------------------------------------ story hooks
func entered(id: String) -> void:
	if academy.scripted or academy.story_seen.has(id) or academy.states[id].finished:return
	academy.story_seen[id]=true
	academy.ui.show_dialogue("",INTRO[id])

func completed(id: String) -> void:
	if id=="w7":
		academy.known["fluens"]=true
		academy.ui.toast("学会新词：fluens · 流动")
	if academy.scripted or not AFTER.has(id):return
	await get_tree().create_timer(1.4).timeout
	if academy.current_id==id and not academy.overlay:academy.ui.show_dialogue("",AFTER[id])
