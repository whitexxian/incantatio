# 连续学院：进度、房间状态与回归审查

2026-11-30。只读审查旧 `versions/asset-archive`，未修改游戏源码或真实玩家存档。
审查文件：core/game.gd、preferences.gd、level_scene.gd、world/world.gd、magic_object.gd、
wizard.gd、ai/duel_ai.gd、ui/spell_composer.gd、tests/test.gd、tests/sim.gd。

## 现有真实数据格式

`Game.SAVE_PATH = user://incantatio_topdown_save.json`；实际根字典：

```json
{
  "done": {"l1": true},
  "seals": {"l1": ["max_casts:1", "used_verb:leva"]},
  "spells": {"leva liber": {"zh": "悬浮书", "n": 2}},
  "slots": ["leva liber", "", "", ""],
  "records": {"l1": {"time": 3.5, "casts": 1, "mana": 9.2, "spells": ["leva liber"]}}
}
```

- `done` 以key存在判定完成；不能把false字段理解为未完成（is_done只调用has）。
- `seals` 是原检查式字符串，complete只合并新增印记；records按最近完成结果覆盖。
- `spells` key为tokenize后规范化正文，value仅`zh/n`。**没有自定义咒语命名字段**；
  `zh`是自动语义翻译，不能冒充玩家起名。可以兼容地新增display_name，但旧规则未实现。
- slots正文数组至少4项；旧loader仅补足不足4项，没有类型/超长/损坏字段验证。
- known words不落盘。`known_words_for(id)`按Levels.order累计到该课；lab_words累计到
  最远已解锁课。顺序包含d1/d2/d3，不能仅遍历l1..l12作解锁检查。
- `Game.equipped_slot`、LevelScene.slot_index、wand_drawn均只在内存中；重启无法恢复。
- 没有player位置、HP/MP、房间对象、敌人、机关或物体状态存档。旧关重开会World.build。

`Preferences.PATH=user://incantatio_preferences.json`独立保存：
`volumes={Master,Music,SFX}`及`bindings`。键盘事件为`{key,ctrl,shift,alt}`，鼠标为`{mouse}`。
保持其独立，不把音量/按键绑到课号或新档；测试可用persist=false隔离。

## 推荐学院存档封装（新格式，尚未实现）

使用独立学院文件，例如`user://incantatio_academy_v1.json`，不覆盖旧SAVE_PATH。

```json
{
  "schema": 1,
  "source": "academy-hd2d",
  "progress": {"done": {}, "seals": {}, "spells": {}, "slots": ["", "", "", ""], "records": {}},
  "player": {"room": "entrance", "position": [0, 0], "hp": 100, "mana": 100, "equipped_slot": 0, "wand_drawn": true},
  "rooms": {},
  "unlocked_links": [],
  "learned_words": [],
  "visited": [],
  "playtime": 0
}
```

旧导入：读取到独立内存，白名单复制done/seals/spells/slots/records，规范化4槽但不改正文语义。
按真实课程顺序推导已开放路段与词汇；已完成房间没有可恢复的旧物理快照，必须标注
“从旧课程记录迁移，物理场景初始状态”，不要宣称恢复此前箱子位置。连续学院的新状态
从首次进入开始记录。新的learned_words可防止玩家回访初课时丢失已学词，但解析仍用原词典。
需要版本、房间ID和对象ID，不存NodePath/instance_id。原子保存采用同目录临时文件→关闭
并验证JSON→保留上次有效备份→rename。损坏新档不应抹掉原档；返回可理解的错误或备份。

## 物体快照字段

每个房间自身快照里使用稳定`object_id`。静态对象按房间ID+原地图cell/显式name确定，
临时造物使用房间持久计数。**objects列表须包含活对象，缺席静态ID形成销毁墓碑**，
否则重建后木栅、靶子、绳索会复活。

| 范围 | MagicObject字段 |
|---|---|
| 身份/解除还原 | kind, substance, base_kind, base_material, base_quals, quals, anchored, conjured, life |
| 位置/动量 | global_position, linear_velocity, prev_vel, launch_vel, height, vertical_speed, falling_spell |
| 悬浮/牵引 | lev_time, lev_goal, lev_speed, lev_height, glide_time, glide_goal, glide_speed, glide_height |
| 路径/停滞 | has_way, path(Array[Vector2]), stuck_t |
| 投掷/状态 | thrown_time, burn_t, heat, melt, thaw, harmless, cast_age, hp_threshold, alive |
| 引用 | conj_owner, held_by, holds, last_caster，全部改存稳定entity ID |
| 非关键表现 | facing, anim_t, flash，可选；不影响目标语义 |

`heft()`、size、mass、physics_material、freeze、collision_layer/mask是类型/材质/状态派生。
恢复种类后调用`_rebuild_shape()`，绑定refs后调用`_update_physics()`，不要持久化RID/shape资源。
**MagicObject.quals值是true；Wizard.quals值是剩余秒数，不能统一转bool。**
冻住/挂在绳上的物体原规则会清除移动timer，恢复顺序要遵循该语义，不强行给冻结物体
续牵引。`hit_cd`键为get_instance_id：需要保存为稳定ID并恢复到新instance ID，或明确
仅重置≤.35秒接触冷却。绝不能把旧instance ID写回来导致随机对象免伤。

## Wizard与敌人快照

同一canonical player可跨模型reparent；3D视觉/摄像机只有一份。需要保存：

- 身份：alive, is_player, display_name, substance, hp/max_hp, mana/max_mana/mana_regen。
- 状态：quals(秒), mat_time, burn_tick, invincible, impact_cd, hurt_flash/flash。
- 运动：position, velocity, height, vertical_speed, heading, spawn_pos；可保存ext_force以避免
  恢复当帧少一次磁力，但下一规则帧会重算。不恢复按键move_input/jump_buffer为“按住”。
- 悬浮/牵引：lev_time/goal/guided/height/strength，glide_time/goal/height/strength。
- 投掷：thrown_time, launch_velocity, launch_height。
- 施法：chant_dmg, cast_recovery；若保留chant，存text、hic、t/total，parsed可由原Parser
  在恢复时重建。**不要持久化Magic.plan预览**，它有当前实体引用，必须重计划。
- 表现：anim_t/walk_phase可保存但不是玩法关键；sprite、shader和CollisionShape不序列化。

敌人HP和alive必须保存，不能在每次DuelAI.setup后又把HP重置为max。
AI状态可选精确保存：tier, active, think_t, move_dir, move_t, last_text, combo_next,
cooldown（咒语文本→秒）。初始setup会修改mana_regen/max_hp/hp，必须setup之后再应用快照。
me/foe/world为引用重建。离开战斗房间需要明确暂停还是继续；不能静默重置boss。

## 房间机制/课程状态

- World.plates：rect/need为地图定义；weight/pressed可保存，然后按恢复后实体重算。
- World.gates：rect来自地图；open/timer保存；shape.disabled按open>.7重建，避免视觉开门
  但真实碰撞仍关闭。timer=.6是原占用/配重宽限，不能改成永久打开替代原规则。
- braziers：按稳定索引保存lit。zones/door/has_door/ledge/grid来自关卡定义，不应重复存可变副本。
- rope：原R同时生成funis(height82)和铁箱(height49)，rope.holds ↔ crate.held_by须双向恢复；
  已烧断绳不可通过World.build默认联系重新绑回。
- World.spawn_timer（决斗每6s补道具）、t可保存。shaking/FX粒子不是玩法状态。
- LevelScene：finished, stats.casts/destroyed/time/mana, obj_ok_t, saw_practice_lift；
  objectives[].done/progress是派生显示值，载入后用原_objective_done重算。
- _finish(true)目前会把player.invincible=true、ai.active=false；连续学院不能把第一课完成
  的invincible一路带进考核。应让课程完成与玩家永久无敌解耦，这是迁移适配，不改战斗免伤规则。

## 引用恢复顺序

1. 暂停该房规则帧与输入；建静态建筑/逻辑墙、区域、机关、门碰撞。
2. 创建唯一player及存活NPC/敌人、存活MagicObject；记录stable ID→node。
3. 先初始化类型/shape，再写入基础材质、quals、位置、高度、HP和timer；造物创建时先不绑定
   owner，避免spawn_object的“同主人最多5件”逻辑错误删除正在载入的对象。
4. 全部node存在后再绑定owner/last_caster/held_by/holds、world.player/enemy/wizards；
   最后恢复AI.me/foe/world，短期hit_cd重新映射。
5. 调用物体_update_physics，更新门碰撞，重算plate。等待一个physics_frame使deferred属性生效。
6. 重新解析记忆咒语并生成新预览；清除悬停目标/鼠标旧room参照；恢复输入和摄像机。

跨门时chant.hic是原房模型局部坐标，不能直接搬到新World同坐标处完成施法。建议在
过门前等待吟唱完成，或把施法上下文绑定源房并实测，不能误施法到另一房间。状态timer
随房暂停与离线计时应有一致政策；首次实现宜暂停未活动房间，不做离线燃烧/死亡。

## 规则模型与3D连接的限制

旧World以0..1280×520的global_position做格子/寻路/边界。不能把12个World Node2D
简单平移到不同坐标仍期望规则正确。每房独立SubViewport+World2D（或其他明确隔离层），
3D bridge转换局部平面/height即可保留旧算法；同World2D重叠将导致跨房碰撞。
不要假定仅关闭Node._physics_process就一定停住刚体积分，要实测暂停后的position/timer。
同一player跨房转移时重新绑定world，移除World.build临时玩家，避免12份玩家/输入/镜头。

## 实测旧基线

后台命令（无可见游戏窗口），APPDATA/LOCALAPPDATA重定向到工作区：

```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path versions/asset-archive res://tests/test.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path versions/asset-archive --fixed-fps 60 res://tests/sim.tscn
```

unit：`TESTS DONE, failures: 0`；sim：12课、原4条替代解法、档案室研究/课后/门口、
d1/d2/d3 AI及lab均PASS，`SIM DONE, failures: 0`。
日志：reports/academy/baseline-unit.log、baseline-sim.log。sim退出仍有旧的16 ObjectDB实例
与6资源未释放提示；不是新学院结果，更不能据此宣称3D学院通过。unit的磁盘往返只写
原工程.godot/course_record_roundtrip.json，结束已移除；sim设置Game.save_to_disk=false。

## 分阶段可执行测试路线

前三课可靠前不要批量扩展。每项同时记录核心状态与对应3D可见状态：

1. 新学院专用测试档，从入口实际走到公共走廊；l2/l3未开放，l1可入。单player/camera。
2. l1：打开研究，保存槽位`trahe liber ad hic`；用原Wizard.begin_cast完成书归架。
   _objective_done(zone)稳定>.5s后才完成；留房继续行动，无结算弹窗。
3. 离开l1→走廊→l2；l1回访书位置和完成档案不重置。关闭并重启专用测试进程，
   四槽/当前槽/HPMP/当前位置/词汇/书/门状态恢复，旧二维存档哈希不变。
4. l2：按原sim走(500,310)→(843,310)，`leva ego`过高台到(1100,260)；验证height
   与3D平台高度匹配、不能从低处穿过ledge。另跑借箱跳跃替代解法，不能只传送位置判通过。
5. l3：`trahe omnis liber ad hic`到目标区域，书自然落稳后计数。跨门回访前三房，
   再重启。确认l4此时解锁；已完成l2高台状态与l3每本书ID保持。
6. 迁移其余原sim路线：l4铁书配重、l5木箱轻化、l6三类靶投掷、d1；l7燃烧/融冰、
   l8冻结落脚点或自身悬浮、l9烧绳落锤、d2；l10分拣、l11磁阶/箱跳；l12造物解除、d3。
7. 每类机制加入中途保存：l4门半开/板压住，l7燃烧.3s和木栅已销毁，l8半空冻结箱，
   l9绳未断与绳已断两档，l10铁/磁材料和否定筛选，敌人半血及法力/状态剩余时间。
8. 用原Parser拒绝未知词/错误语法；吟唱锁定hic、超距/无目标/被墙挡/法力不足/受击中断
   与旧版同结果。所有术式走同一Magic.plan/execute，不添加按课ID特判的成功按钮。
9. 从毕业区步行回到l1，全部开放链接可回访，旧课不回锁，不把已完成时的无敌带入战斗。
10. 最后进行实际3D鼠标瞄准、ray→平面/height映射、前景遮挡和隐藏截图；功能/视觉分验收。

以上为测试计划，不是已运行的新学院测试结果。
