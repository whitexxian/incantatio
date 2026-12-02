class_name Grimoire
extends Control
## The spellbook overlay: vocabulary, grammar, laws of the world, and your spell journal.

signal closed

var known := {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and (Preferences.matches(ev,"grimoire") or Preferences.matches(ev,"menu")):
		get_viewport().set_input_as_handled()
		closed.emit()


func open(known_words: Dictionary) -> void:
	known = known_words
	for c in get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.position = Vector2(96, 40)
	panel.size = Vector2(1088, 640)
	panel.add_theme_stylebox_override("panel",preload("res://scripts/ui/academy_ui.gd").skin("book_frame",24))
	add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var title := Label.new()
	title.text = "魔典"
	title.add_theme_font_override("font", Game.font_title)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Game.GOLD.lightened(0.2))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "合上"
	close.pressed.connect(func(): closed.emit())
	head.add_child(close)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(tabs)
	_tab(tabs, "词汇", _vocab())
	_tab(tabs, "语法", _grammar())
	_tab(tabs, "世界规律", _laws())
	_tab(tabs, "咒语手札", _journal())
	visible = true


func _tab(tabs: TabContainer, name: String, bb: String) -> void:
	var r := RichTextLabel.new()
	r.name = name
	r.bbcode_enabled = true
	r.text = bb
	r.add_theme_font_size_override("normal_font_size", 18)
	r.add_theme_font_override("italics_font", Game.font_rune)
	r.add_theme_font_size_override("italics_font_size", 18)
	r.add_theme_constant_override("line_separation", 4)
	tabs.add_child(r)


static func w(word: String) -> String:
	return "[color=#%s][i]%s[/i][/color]" % [Lex.color_of(word).to_html(false), word]


static func colorize(sentence: String) -> String:
	var parts: Array = []
	for t in sentence.split(" ", false):
		parts.append(w(t) if Lex.WORDS.has(t) else t)
	return " ".join(parts)


func _vocab() -> String:
	var s := "[color=#c8b8a0]词的颜色表示词性。把鼠标停在书写栏下方的词上也能看到释义。[/color]\n\n"
	for pos in Lex.POS_ORDER:
		var lines: Array = []
		for k in Lex.WORDS.keys():
			if Lex.WORDS[k]["pos"] != pos:
				continue
			if known.has(k):
				var d: Dictionary = Lex.WORDS[k]
				var ex: String = ("    例：" + colorize(d["ex"])) if d.has("ex") else ""
				lines.append("  %s  [b]%s[/b] — %s%s" % [w(k), d["zh"], d["note"], ex])
			else:
				lines.append("  [color=#5a5060]？？？  尚未学习[/color]")
		s += "[font_size=19][color=#%s]【%s】[/color][/font_size]\n" % [Lex.POS[pos]["color"].to_html(false), Lex.POS[pos]["zh"]]
		s += "\n".join(lines) + "\n\n"
	return s


func _grammar() -> String:
	return """[font_size=20][color=#ffd890]一、句子骨架[/color][/font_size]
  动词  目标  [in 结果]  [方位 参照]
  %s —— 动词在前，目标紧随其后。

[font_size=20][color=#ffd890]二、名词短语：谁？[/color][/font_size]
  [omnis]  [修饰……]  [名词]  [prope 参照]
  • 不加 %s 时，只选中离施法者 [b]最近的一个[/b]；加上则选中 [b]所有[/b]。
  • 材质与性质放在名词 [b]之前[/b] 作修饰：%s = 铁质的箱子。
  • 修饰词也可以单独成为名词：%s = 最近的铁质物体；%s = 所有燃烧着的东西。
  • %s 否定紧随其后的词：%s = 所有不是铁的球。
  • %s 进一步限定：%s = 对手附近的所有物体。
  • 描述性短语永远不会选中施法者自己，只有 %s 指你自己。

[font_size=20][color=#ffd890]三、同一个词，不同的角色[/color][/font_size]
  同一个 %s：
  • %s —— 修饰：铁质的书（目标）
  • %s —— 结果：把书变成铁
  • %s —— 参照：把书送到最近的铁质物体旁
  • %s —— 配方：凭空造出一本铁书
  书写栏会在每个词下方显示它此刻承担的角色。

[font_size=20][color=#ffd890]四、结果：in[/color][/font_size]
  • in 之后可以是材质、性质或形体，用 %s 叠加：%s
  • %s 表示去除：%s = 熄灭对手身上的火。

[font_size=20][color=#ffd890]五、方位：ad / ab / super[/color][/font_size]
  方位的含义对每个动词都一致——它们只描述「哪里」，动词描述「怎样」：
  • %s 朝向 Y      • %s 远离 Y      • %s Y 的正上方
  leva 平缓悬停，trahe 平稳牵引后落下，iace 笔直猛掷。
  省略方位时：leva 原地升起，trahe 拉到自己身边，iace 掷向光标。

[font_size=20][color=#ffd890]六、并列：et[/color][/font_size]
  %s —— 两组目标一起悬浮。

[font_size=20][color=#ffd890]七、吟唱与法力[/color][/font_size]
  吟唱时间 = 0.25 秒 + 每词 0.07 秒。法力消耗随目标数量与质量增长；作用于巫师的咒语消耗 ×1.5。
""" % [colorize("leva liber"), w("omnis"), colorize("ferrum arca"), colorize("trahe ferrum"), colorize("omnis ardens"),
		w("non"), colorize("omnis non ferrum sphaera"), w("prope"), colorize("omnis res prope hostis"), w("ego"),
		w("ferrum"), colorize("leva ferrum liber"), colorize("muta liber in ferrum"), colorize("trahe liber ad ferrum"), colorize("crea ferrum liber"),
		w("et"), colorize("muta liber in lapis et gravis"), w("non"), colorize("muta hostis in non ardens"),
		colorize("ad Y"), colorize("ab Y"), colorize("super Y"), colorize("leva liber et arca")]


func _laws() -> String:
	return """[font_size=20][color=#ffd890]重量[/color][/font_size]
  质量 = 材质密度 × 形体体积（× 沉重 4 / × 轻盈 ¼）
  密度：纸 1 · 木 2 · 冰 3 · 石 8 · 铁 20      体积：书 1 · 灯 1 · 球 1.5 · 箱 4 · 方块 4
  移动类魔法（leva / trahe / iace）：质量 25 以内全速，更重则按比例变慢，超过 60 完全无法移动。
  压力机关统计压在上面的总质量——包括叠在上面的东西和站在上面的巫师（巫师 30）。

[font_size=20][color=#ffd890]撞击[/color][/font_size]
  撞击力 = 质量 × 速度。撞到巫师造成伤害（石化的巫师免疫）。巫师被高速掷向墙壁或从高处跌落也会受伤。

[font_size=20][color=#ffd890]火[/color][/font_size]
  纸（2.5 秒）与木（6 秒）燃烧殆尽，并点燃一切接触到的可燃物、融化冰、点燃火盆。
  铁与石被点燃后只会[b]炽热[/b]：不会损毁，却会持续引燃接触物，直到被冻结或解咒。
  冰遇火立即融化，融水会浇灭周围燃烧的纸、木与巫师。
  燃烧与冻结相互抵消：对燃烧之物施加冻结只会熄灭它，反之亦然。

[font_size=20][color=#ffd890]冻结[/color][/font_size]
  冻结之物被固定在原处，不受重力、推力与磁力影响——哪怕悬在半空，也可以踩在上面。

[font_size=20][color=#ffd890]磁[/color][/font_size]
  磁性之物吸引 340 像素内所有铁质之物，越近越强。作用力是相互的：轻的一方飞向重的一方；被固定之物不动，另一方被拉过去。

[font_size=20][color=#ffd890]巫师[/color][/font_size]
  巫师的意志会抵抗魔法：任何材质与性质的改变在巫师身上只维持 4 秒，悬浮也只有 4 秒。巫师的形体无法改变。
  铁质巫师：沉重、迟缓、免疫火焰、会被磁力吸引。  石质巫师：无法行动与施法，但免疫一切伤害。
  冰质巫师：脚下打滑，遇火融化并受伤。  纸/木质巫师：轻，易燃。  冻结的巫师：无法移动，仍可施法。
  吟唱期间累计受到 8 点伤害会被打断。

[font_size=20][color=#ffd890]造物[/color][/font_size]
  crea 造出的物体 30 秒后消散；每位巫师最多同时维持 5 件造物。solve 会让造物立刻消散。
"""


func _journal() -> String:
	var spells: Dictionary = Game.save["spells"]
	var s := "[color=#c8b8a0]你已创造并施放过 [b]%d[/b] 种不同的咒语。[/color]\n\n" % spells.size()
	var keys := spells.keys()
	keys.sort()
	for k in keys:
		s += "  %s   [color=#a89880]—— %s  ×%d[/color]\n" % [colorize(k), spells[k]["zh"], int(spells[k]["n"])]
	return s
