# 决斗空间与入口公共区 · 子任务视觉评审

2026-12-01。项目 `versions/academy-continuous`。这份记录只评三场决斗与公共区新增表现，不代表连续学院或商业视觉验收通过。

## 画面问题先行

1. **原决斗障碍仍是高而厚的墙块。** 北西与南东两组原2×2障碍被共享 `room_view.gd` 表现成约1.5m高石墙，遮住其背后小型书本/球的部分轮廓。装饰脚本未改变障碍规则、位置或高度；应由共享表现层下一步把安全掩体做成高度可读、与1.4m角色相称的真实对练掩体，并实测瞄准与投射遮挡。本子任务没有悄悄删掉障碍来接近概念图。
2. **D1/D3 还偏空，层次不足。** 北边功能身份已能区分，但同一套石地板与石窗仍主导整体。D3 有评审帘、中央站立讲台与两侧记录位，却未达到概念中的完整考试剧场气势。不能以“摆上帘子、凳子”判通过。
3. **D2 的玻璃只是有色 PBR 面。** 新北墙是实际玻璃框/支撑/窗格网格，能明显读出温室结构，但没有外部花园、真实透视景深或玻璃折射。育苗槽是少量真实叶片，精度仍不足以匹配概念图的植物群落。
4. **公共大厅仍有共享地面重复问题。** Crossing 地面反复出现双线，会产生图纸网格感；大厅现有书架也像散放在栏墙前，尚未与墙龛成为一体。本脚本只新增目录、阅读台灯、观察仪和长凳，不更改共享公共结构。
5. **大厅新增用途目前属于视觉表达。** 目录牌有实际中文条目、东侧有书与阅读灯、中央偏西有原样板真实浑仪；没有新增目录点击、阅读交互、观察任务或碰撞。不能把这些当成已做完的玩法系统。

## 首轮 → 一轮修正 → 实机证据

| 空间 | 首轮具体问题 | 修正与取舍 | 真实GPU图 |
| --- | --- | --- | --- |
| D1 初阶对练庭 | 北墙墙裙吞掉浅书桌、镜头裁墙顶 | 记录台改为落地站立高度，观察长凳微前移；镜头中心抬高0.5m，保持55°/-14° | `duel-d1-v1-render.png` → `duel-d1-v2-render.png` |
| D2 元素温室考场 | 三座石窗压过玻璃框，育苗槽藏在墙裙后 | 仅移除本房间 `_NorthWall_` 视觉批次，以四个真实温室玻璃模块组成14m北墙；原墙碰撞保留；两端暖/冷观察工作台，中央清空 | `duel-d2-v1-render.png` → `duel-d2-v2-render.png` |
| D3 综合考试剧场 | 评审台隐藏，帘子落在窗中心 | 评审记录面升为站立高度，桌脚落在浅台；帘子改为框窗；保留所有原战斗物件和避让通路 | `duel-d3-v1-render.png` → `duel-d3-v2-render.png` |
| 入口公共大厅 | 原焦点只是裸水晶，目录纸无内容 | 从认可原样板 `props.blend` 完整抽取浑仪与晶核；纸条上绑定中文Label3D，不悬浮于世界；东侧书桌补灯/书，南侧观察凳 | `duel-hall-v1-render.png` → `duel-hall-v2-render.png`；宽取景 `duel-hall-wide-render.png` |

所有截图均来自 Godot 4.7.2 / Vulkan Forward+ / NVIDIA GTX1060 6GB 的真实场景。窗口隐藏并最小化，用 `RenderingServer.force_draw(false)` 获取实际渲染帧；没有把最小化帧率作为性能结论。没有绘制背景图或将概念图接入贴图。

## 概念与资产来源检查

三张独立概念位于 `versions/academy-continuous/art/concepts/d1-concept-v1.png`、`d2-concept-v1.png`、`d3-concept-v1.png`。使用内置 ImageGen，遵循 `reports/hd2d/WORKFLOW.md` 所记录的本3D路线概念例外；逐张完整prompt、原图路径与用途限制保存在 `d1-d2-d3-provenance.json`。

概念中的深观众席、大面积升台与空无障碍地面均未照搬，因为会侵入现有战斗通道、抹除原障碍或改变关卡高度。正式画面采用原3D建筑/家具/道具与本轮必要的真3D补充，未使用废弃AI环境素材。

新增 `duel_details.glb` 含8个完整语义物件：观察长凳、学院垂旗、温室玻璃间架、育苗槽、评审帘、浅评审台、公共目录牌、公共浑仪。前7件由已安装 `gamedev-procedural-modeling` / `gamedev-blender-headless` 技能工作流脚本制作；公共浑仪完整抽取原样板真实模型。木石纹理由既有已验证源继承，布料/土/叶/框架为本轮本地PBR材质。

可编辑源 `art/duel_details.blend`；可重建脚本 `art/duel_build_details.py`；模块与来源清单 `art/duel_details_manifest.json`。无新增外部下载素材。导出GLB已重新导入Blender，8个模块均非空，真实尺寸与三角形记录见 `duel-asset-verification.json`。

## 玩法保护检查

`duel_preview.gd` 在装饰前后比较实际原对象种类、材质、位置、高度、玩家出生点、对手HP/位置、AI tier与spawn_pool，D1/D2/D3全部相等；三间新增家具碰撞均为0。实际日志 `duel-preview-v2.log`。原北边界半格深约0.615m，低矮家具主要位于该边界；站立记录面有浅挑出，低于原角色中心可接近极限约0.765m，不新增行走、投射或目标碰撞。

关卡/布局/AI源文件哈希与 `course_manifest.json` 相符：

- `scripts/data/levels.gd`: `d4cba18944202c2fa94c4195669591c8baaf7beb7c493d25ec292a6501363ee7`
- `scripts/data/topdown_layouts.gd`: `2ce0ef0b84ec209058b581bc64e3efd35dc10d88eb428a2d4fe3e35d9a5f8ac6`
- `scripts/ai/duel_ai.gd`: `c83bc563d978ac23c820f9ea704efc79cb1b990808f6f2ff79c070ce85a86be4`

此检查证明装饰阶段未改战斗状态和规则数据，**没有**重新证明玩家胜利、AI完整施咒、整场动态瞄准/闪避、存档或UI。它们仍需父任务的全流程实机/回归验证。日志保留环境已有的证书存储读取错误，未出现本脚本解析错误。

## 集成接口与边界

`academy/duel_room_decor.gd` 无 `class_name`，提供 `static decorate(view)` 与可选 `static decorate_hall(root,bank)`。三间房的desc需为14×8m；共享room_view应先跳过通用教师讲台，再调用装饰。D2替换的是北墙**视觉**，原模型碰撞不变。大厅hook仅新增Node3D，不重排既有大厅物件。

本子任务未编辑共享root文件。最终运行仍依赖父任务把hook接入正常房间与大厅构建，并重导出可编辑场景。当前可交付结论：资源可集成，独立GPU一轮修正已完成，整体美术未验收。
