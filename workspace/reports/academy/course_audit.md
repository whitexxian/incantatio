# 连续 HD-2D 学院：现有教学与规则源审查

审查日期：2026-11-30。只读源代码审查，不修改旧游戏、规则或关卡；不把旧测试脚本存在说成
本轮已执行。机器清单见同目录 course_manifest.json，包含原文目标、印记、提示、已学词与
tests/sim.gd 的准确施法/移动步骤。

## 一、真实顺序与范围

`Levels.order()` 实际顺序：

`l1 → l2 → l3 → l4 → l5 → l6 → d1 → l7 → l8 → l9 → d2 → l10 → l11 → l12 → d3`。

这是12个教学课题及3场额外实战，不应漏掉决斗后仍宣称保留完整序章。33词依次累积；
`lab` 在l1完成后开放，提供已学词自由实验。学院空间可将相邻课放入同一功能翼或夹层，
机器清单的 `room_group_proposal` 是本次空间建议，不是原有事实或玩法改动。

| ID / 课题 | 新词 | 实际通关条件与关键对象 | 原模拟脚本证明的路线 / 替代路线 |
|---|---|---|---|
| l1 第一句咒语 | leva trahe liber ad hic | 1本纸书，进入Z归还区且落稳；另有可动/固定镇纸练习 | `trahe liber ad hic`落点(640,244)；workshop另验证先leva再trahe |
| l2 高处的门 | arca ego super | 木箱1个，x=880后地面高43；玩家到E出口 | `leva ego`越台；替代：箱到(857,263)，连续跳箱/高台，不对自己施法 |
| l3 满地书海 | omnis | 5本纸书全部进入Z并落稳 | `trahe omnis liber ad hic`至(640,175)，等待散开落稳 |
| l4 压力机关 | muta in lapis ferrum charta gravis et | 纸书、需15重量的板、联动闸门；穿门到E | 变铁书→牵引到板→步行穿门；提示另有石+gravis、改形体增加体积，非模拟已验证路线 |
| l5 不动之箱 | lignum levis | 唯一通道被80质量铁箱堵塞；到E | 木化箱→牵引移开→通过；提示另有levis、改成liber |
| l6 决斗预备：靶场 | iace ab sphaera hostis | 纸书/石球/木球；2木靶阈600、1铁靶阈9000；所有simulacrum销毁 | 三发：纸书打上木靶、石球打铁靶、木球打下木靶 |
| d1 学徒决斗：皮普 | 无 | 敌巫师死亡，AI tier1，hp80，敌法力恢复7 | 旧sim只验25秒内AI≥3次真实施法且移动>65像素；不证明玩家已胜利 |
| l7 冰与木 | ardens gelidus glacies lucerna | 木栅与冰块串联堵路，铁灯自带ardens、2书；清路到E | 直接点燃木栅并融冰；替代：两次牵引长明灯，间接烧毁木栅 |
| l8 冰桥 | res | x480..720宽240深渊；2木箱和1书；跨渊到E | `leva ego`直接跨越；替代：两个箱悬浮后冻结，跳箱成桥，不对自己施法 |
| l9 悬锤 | prope | 绳高82、悬吊铁箱高49质量80；底板需40；开门到E | 点燃绳并等待铁箱落板，再穿门；替代配重路线仅在提示，不是本sim已验证路线 |
| d2 烈焰之徒：恩珀 | 无 | AI tier2，hp100，法力恢复8；敌死亡 | 与d1相同AI行为烟测范围，不能当玩家通关证据 |
| l10 分拣 | magnes non | 3铁球入Z、3木球+1石球入Y；均需落稳 | 两句肯定/否定批量牵引；磁铁吸引路线属现有提示/语义但不在sim主路线 |
| l11 磁之阶梯 | 无 | 禁leva/trahe；高台51，木箱、铁球、固定铁方块；到E | 自身magnes+跳跃登台；替代：先登木箱，再levis轻跳，不用magnes |
| l12 无中生有 | crea cubus solve | 禁leva/trahe；宽200深渊、永久造物石墙；到E | `iace ego ad hic`越渊，`solve omnis cubus`除墙；提示另有冻结造物阶梯 |
| d3 毕业决斗：维克丝 | 无 | AI tier3，hp120，法力恢复8.5；敌死亡 | 旧sim仍只是AI施法/移动行为烟测，正式迁移需补胜负和复活流程 |

所有课程可选印记的精确 `check` 和文案已在 JSON 中逐条保存，避免在摘要里改写规则。
其中l4有3项、l5有3项、l12有3项，其余每课2项；不是所有课固定两个额外目标。

## 二、完成判定不能简化

`level_scene.gd:_objective_done()`：

- reach：要求 `world.has_door && world.door.has_point(player.global_position)`。没有额外
  “高度大于阈值”的完成判断，高台限制由原物理/World.can_cross实现；3D桥不能绕过模型。
- zone：逐对象检查 alive、kind、材质（`!ferrum`反选）、中心在区内、速度<40、lev_time≤0、
  glide_time≤0，且高度与地面差<4。仅把书拖到区上空不能完成。
- destroy：没有存活的对应kind对象。
- defeat：enemy不空且not alive。lit也有原实现，但12课当前没有该类型目标。
- 全目标需连续成立0.5秒以上才完成。原印记依赖每课施法/销毁统计，而非只看最后状态。

当前成功流程已经没有强制大型结算：`_finish(true)`保持active=true、toast反馈、收课程
档案并允许继续走动；l1导师和门状态更新。迁移不应重新发明旧版已经移除的结算循环。
非决斗玩家默认invincible=true、mana_regen30；决斗玩家mana_regen9、正常受伤。此项属于
已有难度规则，不应随3D美术迁移擅自改变。AI与玩家都用同一解析/计划/执行管线。

## 三、复用规则的推荐边界

规则链完整保留：`SpellParser.parse(text,known,ban)` → `Wizard.begin_cast()` →
`Magic.plan()` → 原吟唱 → 完成时再次plan → `Magic.execute()`。`Magic`包含目标选择、
代价、体积/质量/材质转换、悬浮/牵引/投掷/造物/解咒；`World`处理火、冰、磁、压力板、
门与碰撞；`MagicObject`和`Wizard`处理具体状态、运动、受击及高度。

隐藏SubViewport内保留Node2D规则模型、外部3D同步表现是可行的低风险桥接路线。它不是
把2D环境图拿来当3D背景：隐藏模型只管理规则，所有可见建筑/家具应为当前真实3D资产。
建议每室独立 `World2D`，canonical坐标始终保留1280×520；3D房间的世界偏移仅由表现层
转换。这样不会把原格子目标、LOS、路径和高度计算变成另一套规则。

不能直接把旧LevelScene的完整UI/World.build不加处理放到隐藏节点：

1. World.build会硬载archive/curriculum的2D美术、创建Camera2D与玩家；应在复制的适配
   层剥离表现和玩家创建，或派生World覆盖创建钩子，不修改原工程。
2. World类型被DuelAI、Wizard等直接引用，简单用不兼容的纯字典世界替换会破坏静态类型。
3. World方法广泛使用 `global_position`，zones/door/plates却按canonical常量保存。不要
   让2D节点随3D房间坐标平移/缩放，否则这些判定不再在同一坐标系。
4. 3D鼠标射线命中实体时，hic应转换为该规则实体 `draw_bounds().get_center()`；这个2D
   选取范围已减去height_offset。单纯用射线地面X/Z会漏点高处绳或悬浮物。空地参照则映射
   地面坐标；Magic会自行区分hic实体与位置，并用实体真实地面position作ad/super参照。
5. 固定55°镜头下，移动输入应先转为学院平面方向，再写入唯一Wizard.move_input；不要
   同时让CharacterBody3D与Wizard各自移动并相互抢位置。3D角色是规则实体的表现代理。
6. height是独立的垂直量，ground_height返回高台43/51或深渊-120；3D位置应使用地面
   X/Z与height→Y映射，不能把draw_position已减掉的高度又计算一次。

## 四、唯一玩家、回访及存档

每室可以保留机关/对象模型，但只有一个实际玩家Wizard和一个3D玩家代理。转室时：
从旧world.wizards删除共享玩家，重设其world、新parent、local/canonical position、
spawn_pos，并加入新world.wizards/world.player；生命/法力/当前材质/性质按既有规则延续。
另一个房间保留旧player引用可能导致旧火/磁规则错误作用于当前玩家，必须处理。

World._process的l1导师和duel的补给生成会访问player，旧室player=null时不能继续走这段。
若离室采用暂停冻结，`process_mode=DISABLED`不会自动暂停PhysicsServer里的RigidBody2D；
应保存并显式freeze对象，再在回访时恢复原freeze状态。若选择持续模拟，必须去除悬空的
玩家引用并正确调度课程目标、AI与补给。不要把暂停后台房间误称为跨房间真实物理互动。

Game原存档只有 `done,seals,spells,slots,records`，equipped_slot只是内存变量；没有玩家
位置、机关/对象状态，不能只调用Game.save_game就声称支持持久世界。建议新学院存档
另设schema和文件名，保留原字段以兼容旧手札/四槽，不覆盖旧二维存档。

最小快照字段：

- 课程：completed、目标稳定时间、每课统计casts/mana/time/destroyed、已读教学、解锁状态。
- 对象：稳定UID、kind/substance/base_kind/base_material/base_quals、alive或销毁墓碑、
  position、height、vertical_speed、linear_velocity、quals及时间、anchored、conjured、
  life（永久造物为-1）、lev/glide/thrown计时与目标/速度、heat/burn/melt/thaw。
- 引用：held_by/holds/conj_owner/last_caster使用稳定UID，不能保存get_instance_id。
- 机关：各plate/gate状态、门open/timer、brazier.lit；还原后同步CollisionShape.disabled。
- 玩家与AI：所在房间/位置、hp/mana、substance/mat_time、quals、height、活跃施法状态
  （或明确只在无吟唱时保存）、spawn_pos；敌hp/alive及必要AI冷却。

恢复时应避免触发正常销毁/统计事件重复计算印记；先恢复实体，再解析绳/被吊箱等引用。
旧Game.is_done/is_unlocked/known_words_for/record_spell/complete继续作课程和手札的权威
接口。按原顺序完整走通、回访及重启恢复均需独立新测试。

## 五、已发现的原内容问题与测试边界

- **d2提示包含未学词non。** non在l10才首次解锁，d2的Game.known_words_for不包含它。
  安全内容修正可改提示为已学gelidus或ferrum，不要静默前移词汇或改解析规则。
- 旧sim中的12课及4条明确替代路线可直接成为迁移回归依据；其中d1/d2/d3只证明AI会用
  魔法和移动，不能代替玩家击败全部Boss的实际流程测试。
- 通过原2D模拟不证明3D射线、遮挡或物体表现正确；实际截图/点击与步行连通另行验收。
- JSON里的坐标都是原始规则坐标，房间分组是建议。任何新布局若修改canonical位置，必须
  同时验证原解法的距离、LOS、物体可达性与高度，不得只改3D代理而让碰撞/目标留在旧地。

源文件：scripts/data/levels.gd、topdown_layouts.gd；scripts/world/world.gd、wizard.gd、
magic_object.gd；scripts/magic/{lex,parser,magic}.gd；scripts/level_scene.gd、core/game.gd；
scripts/ai/duel_ai.gd；tests/sim.gd。路径均相对versions/asset-archive。
