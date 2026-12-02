# L7–L9 元素房间：逐间概念、三维构图及实机自评

2026-12-01。仅修改连续学院表现层及本文件列明的新资产。此记录是构图子任务自评，需 Root 另作整体/动态独立复查；不据模型数量、功能快照或截图存在宣布视觉达标。

## 用途与受保护的规则

原始依据为 `versions/asset-archive/scripts/data/levels.gd`、`topdown_layouts.gd`、`reports/academy/course_manifest.json`；房间尺寸来自新学院空间计划。没有改动词汇、选取、施法、机关、敌人、目标、进度或存档。

| 房间 | 原规则及空间用途 | 本次表现层构图 |
| --- | --- | --- |
| L7，12×8m | 第17列木障、第23列冰障；移动长明灯借火与直接施法均保留；2本书、灯、木障、冰块共5个原对象 | 西北配药/热交换工作湾，东后墙冷收集槽；原4m深度工作线保持空旷，依次看见灯、木障、冰障 |
| L8，14×8m | 12..17列深渊；2箱1书；冻结悬空箱作落脚与自身悬浮多解 | 坑内真实挡土墙与深度刻度；两岸仪器/观察工作湾；没有添加可走桥、栏杆跨梁或坑上台面 |
| L9，12×8m | 原绳高82px、悬铁箱高49px；40重量压板；第23列三格门；烧绳与另送配重多解 | 石墩连接的悬臂、吊轮、原绳与跟随原held_by关系的短吊索；左侧绳具检验工作湾，中央压板周围留空 |

坐标按 `model.scene_factor` 缩放原像素，再除80转换米制；原对象高度不随房间扩张。L9吊轮末端在原绳顶部附近1.72m，补充吊索只表现连接，在绳或持有关系消失后隐藏，不生成语义对象/目标/碰撞。

## 每间的概念参考

按顺序分别调用内置 ImageGen，未使用CLI/API回退。参考为 `reports/hd2d/concept.png`；采用了该分支 `reports/hd2d/WORKFLOW.md` 明确记录的新3D路线概念授权。所有生成图仅为搭建参考，没有作为天空、背景、墙板、地板或模型贴图。

- `versions/academy-continuous/art/concepts/l7-fire-ice-concept-v1.png`，同名txt保留完整提示和来源。
- `versions/academy-continuous/art/concepts/l8-bridge-concept-v1.png`，同名txt保留完整提示和来源。
- `versions/academy-continuous/art/concepts/l9-suspension-concept-v1.png`，同名txt保留完整提示和来源。

概念不能覆盖规则：L7生成图的南端分隔不完整、开口比例也非原格宽，未照抄；L8概念的已冻悬箱只是解法想象，真实初始场景保留两只未冻结木箱；L9概念的横向吊臂和大范围地面金框未照抄，避免假支撑与新增地面教学符号。三图的花纹密度和光照只是方向，当前实机并未达到相同品质。

## 资产与复建

现成：沿用原样板正式 `modules`、`furniture`、`decor` 资源及其程序化石木PNG材质。没有重新引入旧AI环境资产。

专属补充：使用已安装 `gamedev-blender-headless` 技能制作六种完整3D构件：ThermalCabinet、ColdReceiver、CalibrationPanel、SuspensionRig、RopeToolRack、TrenchLiner。采用现有学院PBR材质，另有实色PBR铁材。无需新下载素材。源与输出：

- `versions/academy-continuous/art/elemental_build.py`：幂等生成，可重复运行。
- `versions/academy-continuous/art/elemental_details.blend`：保留279件可编辑原构件，合批前保存；`.blend1`为上轮源备份。
- `versions/academy-continuous/art/elemental_manifest.json`：坐标、逐模块边界、件数和三角数；第二轮总88460三角。
- `versions/academy-continuous/assets/models/elemental_details.glb`：常规Godot导入；按模块/材质合批，材质纹理由GLB实际嵌入/导入。没有运行时解析art目录GLB。
- `versions/academy-continuous/academy/elemental_room_decor.gd`：`extends RefCounted`，无class_name，`static decorate(view)`；公共接入由Root负责。
- `versions/academy-continuous/art/elemental_sling.gd`：表现用短吊索，无规则改动。
- `versions/academy-continuous/art/elemental_preview.gd/.tscn`：独立逐房预览，隔离规则平面，`Preferences.persist=false`。

复建：

```powershell
& .\tools\hd2d\blender\blender-4.5.17-windows-x64\blender.exe -b --factory-startup --python .\versions\academy-continuous\art\elemental_build.py
$env:APPDATA='D:/ma_less/.runtime/appdata'
& .\.godot_bin\Godot_v4.7.2-stable_win64_console.exe --headless --editor --path .\versions\academy-continuous --import
& .\.godot_bin\Godot_v4.7.2-stable_win64_console.exe --path .\versions\academy-continuous --resolution 1280x720 --rendering-driver vulkan --minimized res://art/elemental_preview.tscn
```

预览使用 `RenderingServer.force_draw(false)` 从实际Vulkan GTX1060渲染取图，非headless假渲染；窗口最小化因此这些截图不用于性能结论。无玩家存档写入。首轮before截图及最后render均保存，前后相同55°、水平偏转14°、1280×720视角。

## L7 实机问题与修改

第一轮 `elemental-l7-before.png`：两道分隔与实验湾身份成立，中央火源可见，木障具木质轮廓；低冰块在两墙的明亮顶面之间偏弱，容易漏看。第二轮只增加冰块附近微弱冷反光，得到 `elemental-l7-render.png`，未升高原冰块或给其增加假碰撞。

保留问题：原cubus支撑高度20px对应.25m，当前冰障也只能读成低冰块，未达到概念中高冰障的视觉力度。直接放大模型会与可站立顶面不一致，此处交由Root在原规则保护下评估。木障仍低于角色且开口窄，后续动态施法/通过时需独立看清。普通工作湾没有挤占原借火路线，但当前材质/灯光仍偏均匀温黄，未达到概念的冷暖/阴影层级。

## L8 实机问题与修改

第一轮 `elemental-l8-before.png`：真实坑壁和刻度给出厚度，但普通米色底板仍像可走的下沉通道，可能误导掉落风险。第二轮识别原pit MultiMesh组，仅将底板现有材质压暗为蓝黑，不新增地面或碰撞，得到 `elemental-l8-render.png`。两只可用木箱仍单独留在西岸，坑上未放任何预制踏脚石。

保留问题：大幅空地符合抛送/自身悬浮路线，尚不能仅凭留白认定构图精美；远岸观察槽的辨识度较一般，需通过连续学院行走时的镜头验证其不会压过跨渊焦点。坑壁深1.375m，原规则底高-1.5m未变，当前只证明深度读法改善，不宣布深渊氛围已精调完成。

## L9 实机问题与修改

第一轮 `elemental-l9-before.png`：原悬箱与压板能看到，支撑确实连接北墙，但粗直吊臂在投影中压住绳索，北端高支架也遮开彩窗。第二轮将吊臂减细、取消大下沿、将北墙锚点向右移到石墩，作斜悬臂而保持吊轮端点不变；得到 `elemental-l9-render.png`。

`elemental-l9-suspension-detail.png` 为同一真实场景近景：可检查墙锚、三角撑、吊轮、原绳、三束短吊索、低悬铁箱和下面压板。没有给绳添加额外施法目标或占地立柱。

保留问题：原绳高度和低箱厚度决定吊索视觉尺度小，整个房间视角下仍需看火传播/断绳动态，不能以近景清楚替代完整镜头可读性。吊臂支持真实，但机械传动线只表现背墙的连接段，并非可操作控制器；不把它解释为新增玩法。

## 规则检查与尚未检查

独立预览在装饰前/后比较原对象的种类、材质、平面位置、高度、锚定、存活、状态、悬挂关系，以及压板、门、出口和原网格，三房均 `snapshot_equal=true`。GPU日志见 `elemental-preview-final.log`；构建与导入日志独立以 `elemental-*` 命名。L7对象5/压板0/门0；L8对象3/压板0/门0；L9对象4/压板1/门1。

这些只是表现层规则保护检查。全学院原解法、借火/直接施法、冻结箱桥/自身悬浮、烧绳/另送配重的动态回归，以及连续入口、UI、NPC、空手和设置，由Root接入后执行。预览刻意不写玩家档。既有Windows证书存储错误仍在启动日志中；部分预览退出有4个ObjectDB/2资源释放提示，不据本轮视觉修改声称已解决。

本次构图未引入地上文字、箭头、装饰性假门、散落HUD或高密度桌椅地毯；整体仍需保持十二项反思中的UI归属、同字号任务、词性间距、咒印、NPC与设置等公共要求。无独立视觉验收结论。

## 2026-12-01 灯具/桌面锚点复核

按Root独立复查修正：L8 ReadingLamp移至 `(4.42,0,1.20)` 地面，灯脚在书桌东侧、原跨渊操作线北方，距坑沿至少.538m（按整个灯罩外廓）。L7 AlchemyKit改为.97m；L8 StudyTrinkets改为.85m；L9工作台StudyTrinkets改为.97m。没有更改其余构图或模型比例。

原导出GLB经Blender重新导入测量，结果在 `elemental-proportions.json` / `elemental-proportions.log`；复查源为 `art/elemental_scale_check.py`，只读模型、不重新输出资产。ReadingLamp包围尺寸 `.584×.584×1.735m`，最高点1.745m（含顶饰），基底.01m，确认是完整落地灯。StudyTrinkets `.840×.250×.112m`，AlchemyKit `1.569×.562×.901m`。阅读桌写字嵌面顶约.839m、边饰.847m（总高.922m含自带墨瓶）；炼金台石板顶.9765m（整体1.225m含后栏饰），因此此前以碰撞盒.88/1.08m作台面高度是错误做法。本轮改用实际支撑面/锚点。

同组自制模块重新导入边界与源清单一致：ThermalCabinet高1.965m、ColdReceiver最高1.696m（盆沿约1m，含水嘴）、CalibrationPanel高.91m（底.625/顶1.535）、SuspensionRig顶1.995m/吊轮中心1.72m、RopeToolRack底.73/顶1.71m、TrenchLiner底-1.375/顶-.015m，未发现额外整体缩放错误。L7原.25m冰块仍是先前列明的视觉限制。

L9短吊索已单独提供 `Elemental.build_live(view)`，按房号和节点名防重复创建。其根节点 `ElementalSling` 标记 `live_mechanism=true`，由现有静态导出过滤器排除，BakedRoomView可在加载静态布景后调用重建。`decorate`仍为运行时构图调用一次该接口。GPU截图已更新，规则快照仍三房一致；日志 `elemental-fixture-fix.log`。
