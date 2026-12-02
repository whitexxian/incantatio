# 第4—6课独立构图复查 · 2026-11-30

本轮交付是三间可接入的真实3D构图，不宣告学院整体或商业美术验收通过。未修改词法、魔法、物理、目标、NPC规则或存档。所有环境/家具/器具复用原样板正式GLB；没有使用图像背景，没有ImageGen，没有补造2D环境资源，也没有新增需要追溯来源的模型。

代码：`versions/academy-continuous/academy/alchemy_room_decor.gd`。接口 `static decorate(view)`；带 `alchemy_composed` 元数据，重复调用不会叠家具。主工程应跳过这三课的通用工作台/讲台布置后调用本接口。预览：`art/alchemy_preview.tscn` / `art/alchemy_preview.gd`。

## 先看画面的结论

- **l4 配重实验室**：北侧工作台和西侧材料参考架组成教学工作区，南侧笔记桌退到次要位置；中部原书、压力板和东闸门形成一条能读出的操作序列。东侧保留安静复核桌。入口到板、板到门之间未追加家具，七件家具通过原安全放置接口建立窄脚底碰撞。问题是地砖的黑色等距网格仍过于明显，北侧高窗色彩较弱，与概念图的石质/暮色关系还有差距。西架从此镜头主要看见端板，储物语义不够直观；不可据‘摆了书架’宣告成立。
- **l5 物料库**：左右两间分别为入库登记和材料复核，工作台贴北边，参考柜退到外墙，南端是记录桌，原有两段横隔墙继续保留。七件家具未占中部唯一狭口。**阻断项**：原铁箱沿用木箱 mesh，且站立支持高度18px让它在斜镜头下被南侧隔墙挡住。画面不能清楚表达‘过重铁箱堵住通道’。需主工程调整材质表现及局部墙切面/机关可见性，不能以家具完成撤销此项。默认导师(3.1,1.55)m也太贴北台前沿，建议此间独立放到(1.55,1.8)m。
- **l6 练习靶场**：讲台和记录桌仅在西侧，东侧三靶独立列出，东墙以原石墙模块补低矮连续安全背板。中部没有亮色地面箭头、文字、射击线或不可互动的重复弹药。三条发射通道和靶前绕行区保留。四件家具少于前两课，是安全空间的主动留白。问题仍是过强地砖网格让空地像测试平面，原球、纸书在完整房间画幅下较小，主工程须在正式游戏镜头及目标反馈下再次检查；这不通过堆装饰解决。
- **共享建筑问题**：RoomShell东西侧原半圆门户仍可在画面中看见。应核实出口一侧的实义和另一侧封洞后的墙体读法，避免制造假入口。此项属于主工程共享壳体，不在本交付里偷偷改动。

## 实际证据与范围

实际启动 Godot 4.7.2，隐藏窗口，1280×900请求画布（项目viewport最终保存1280×720），55°/-14°正交镜头，完整房间观察尺寸12.7m，原主角作为尺度参照。最初Compatibility渲染仅用于首次查看；最终以下图片已由 **Vulkan Forward+ / GTX1060 6GB** 的二轮真实渲染覆盖：

- `alchemy-l4-render.png`
- `alchemy-l5-render.png`
- `alchemy-l6-render.png`

三张最终图均已分别打开检查。光照采用当前学院原环境、太阳和原暖色/冷色局部灯具，不用合成后期修图。日志 `alchemy-preview.log` 有三间实际取图及家具脚底数量7/7/4；`alchemy-preview-err.log` 仅有Windows根证书读取提示，没有脚本错误或对象泄露提示。首轮预览缺少释放预览Wizard的退出泄露已在预览脚本修正。

预览只验证了实际几何、比例、对象可见程度与静态通路，没有冒充完整游戏窗口，没有HUD，没有导师对白，没有执行施法或替代解法回归。实际游戏HUD占幅、移动遮挡、NPC交谈、施法距离、铁箱移动和三靶撞击需要主工程集成后分别验证。

源资源：`assets/modules/furniture/{Library_West_North,Library_West_South,Alchemy_Workbench,Teacher_Lectern,Desk_Study_A,Desk_Study_B,Desk_Study_A_chair,Desk_Study_B_chair}.glb`；`assets/modules/decor/{AlchemyKit,StudyTrinkets,ReadingLamp,Planter,WallSconce}.glb`；靶场背板使用 `assets/modules/modules/FullWall2.glb`。所有资源保留原网格和材质，仅背板做空间尺度适配。

复现命令（APPDATA仅指向独立测试目录）：

```powershell
$env:APPDATA='D:/ma_less/.runtime/appdata'
& D:/ma_less/.godot_bin/Godot_v4.7.2-stable_win64_console.exe --path D:/ma_less/versions/academy-continuous --resolution 1280x900 res://art/alchemy_preview.tscn
```

此交付保留原十二项反思。UI和NPC表现未在独立预览中改写或验收。独立复查优先指出画面与玩法读法问题，不以新增数量、渲染存在、脚本通过或资源来源正确替代视觉评价。
