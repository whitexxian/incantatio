# 水轮厅独立共享规则世界

当前实现只供 `versions/academy-continuous` 的独立建筑样段，不修改默认入口或推广至全章。

## 构建与调度

`preload("res://academy/waterhall_world.gd").new()`，加入有独立 `World2D` 的 `SubViewport` 后调用 `build_study(manifest,sharedWizard)`。manifest 使用 `art/waterhall_manifest.json` 原始米制字典；全局显示原点为 `[36,0,-30]`，本世界所有实体位置为局部米×80。

`set_active(true/false)` 是唯一启停接口。世界自己在物理循环中逐个调用原实体 `_physics_process`，为每个原函数提供对应高度上下文；实体自动物理回调保持关闭。不要在入口或研究面板另行打开 `Wizard/MagicObject.set_physics_process(true)`。每次循环最后将查询上下文恢复玩家。

## 高度和鼠标

- `heightfield(point_px,altitude_px)` / `support_height(point_px,altitude_px)`：按当前脚高选择真实支撑层，不自动取最高楼板。
- `ground_height(point_px)`：采用当前实体上下文。原 `Wizard` 与 `MagicObject` 每帧调用时由世界设置正确上下文。
- 空地射线命中实际楼面后调用 `set_aim_surface(point_px,height_px)`；命中实体或离开有效楼面时调用 `clear_aim_surface()`。该覆盖只作用于准确空地落点，不覆盖实体自己的脚底查询。
- `set_respawn(point_px,height_px)`：明确重生层。下层传0，上廊传192。不要让跌落中的旧负高度参与选择出生地楼层。
- `spawn_upper`、`spawn_ground`、`boss_spawn`、`encounter_start` 均为局部像素 `Vector2`。上层脚高2.4m=192px。

楼梯读取真实 `path_xyz`、宽度和 `.15m` 梯级，只有楼梯范围允许14px局部步进；其他地方保持原2px容差。放下的公共桥有真实 `.04m=3.2px` 板口，仅桥区允许4px接缝。没有改变跑速、跳跃初速、悬浮速度或法力代价。

静态碰撞使用manifest真实Y范围，各实体按脚高与实际胶囊/物件高度分离碰撞；上廊不会挡住廊下行人，也不会吸起廊下物件。沿用角色现有1.10m胶囊（88px），上升时夹在真实廊板底面。角色billboard视觉遮挡仍由入口/View独立评审。

## 共享规则与事件

原w3群按 `(.5+oldZ,18-oldX)m` 旋转，原w7按 `(8+oldX,1.5+oldZ)m` 平移；从隔离临时原ModelWorld提取材质、性质、锚定、HP、体积对应形体与机关，不把旧ASCII墙搬入新建筑。

所有物件共同参与原Magic选择、物理与跨区移动。`set_meta("event",...)` 和稳定 `original_id` 供View/记录使用，不是Magic筛选条件。只有机关输入分组：w3门只读w3轮座，傀儡动力只读w7轮座。

`event_points` 保留转换后的原目标区域；`event_done("w3")` 要求原门开启并到达原目标区；`event_done("w7")` 要求原machina已真实销毁；`event_done("return_bridge")` 读取实际绳与桥状态。此世界不调用 `Game.complete`。

遭遇在玩家走入设备区或主动对原w7物件施咒时激活。复用原傀儡投石、护甲、冲量阈值、三击、每击喷汽和永久烧纸轮解法，没有新增不可见免疫。

蒸汽是用户批准的建筑作用域适配：原w7的16×6.5m设备体量，即局部矩形 `(8,1.5,16,6.5)m`。任何来源的水/轮进入该区域都受影响，上方真实廊板覆盖的高层排除；不按event标签免疫。`steam_released(rect_px)` 信号提供同一像素区域给可见白汽反馈。

公共尾水为312个真实、可选择、可冻结/融解的静水格，没有新增fluens源。冰顶保持可见水面Y0；沉物支撑采用manifest实际渠底（当前尾水-1.8m），保留原熄火/冲回阈值。桥绳保持局部 `(14,18.7)m`、高82px，南岸不能在420px外提前烧断。

## 施法距离

此世界设置 `cast_range=420` 与 `uniform_cast_range=true`。Root对原Magic造物分支添加了有条件的统一距离检查；默认关卡不打开此开关。本世界不另造一套预览或执行规则，二者使用同一个 `Magic.plan`。

## 测试入口

```powershell
$env:APPDATA='D:/ma_less/.runtime/appdata'
& D:/ma_less/.godot_bin/Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path D:/ma_less/versions/academy-continuous res://academy/waterhall_rule_tests.tscn --quit-after 6000
```

使用独立`.tscn`以初始化现有autoload，不用`--script`直接运行测试脚本。`-- --boss-only`可单独复测原傀儡闭环。最终结果、哈希和限制见 `rules-final-summary.json`；标准输出/错误分别保存，不把退出码单独当成通过依据。

## 限制

这是规则与建筑接口检查，不是视觉验收或完整人工试玩。入口/UI/View、全套真实遮挡、鼠标在复杂几何边缘的拾取由Root样段负责。路径规划使用真实建筑bounds的40px动态AStar及原局部直线清障，未实现独立的多层AI寻路。保存恢复必须由入口根据 `original_id`/稳定UID补回event元数据，现有通用Store不保存任意meta。该限制不能通过伪造进度或预填胜利来掩盖。
