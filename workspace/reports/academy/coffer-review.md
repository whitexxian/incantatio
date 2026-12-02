# 可攀爬低箱资源 · 2026-11-30

新增专属3D补充资源，沿用原样板材质，不是现成素材切片，也不是把旧Crate压扁。魔法、质量、碰撞、任务与支撑规则未修改。

## 交付与接入

- 可编辑源：`versions/academy-continuous/art/coffer_assets.blend`
- 可复建脚本：`versions/academy-continuous/art/coffer_build.py`
- 尺寸/材质/往返记录：`versions/academy-continuous/art/coffer_manifest.json`
- 正式GLB：`versions/academy-continuous/assets/models/coffer_assets.glb`
- GLB语义根：`WoodCoffer`、`IronCoffer`；各根局部变换identity，脚底0。
- **Godot尺寸X×Y×Z均为0.5×0.225×0.5米**；Blender X×Y×Z为0.5×0.5×0.225米。高度直接匹配18px/80，无需Y缩放。若root已有针对旧Crate的缩放逻辑，应对这两个原生低箱保持scale.ONE。
- 木箱39个独立可编辑部件、4156三角形；铁箱38个独立可编辑部件、4048三角形。GLB仅按语义根与材质合批，共7批。两种根都可直接重复实例化。

## 造型与材质

比例按宽高2.22重新建模：接地底座、厚角柱、两层侧板、盖下暗缝、抬起的盖框、正面锁扣、左右U形提把、背面铰链、少量L形包角均为几何。

木箱保留三块宽木盖板和大面积木侧板，原样append `wood` / `wood_dark` / `wood_light`，保留原打包木纹与法线。铁箱采用整块折边铁盖和压制中央面板，避免把木板结构换灰色。主要材质直接append `academy_props.blend` 的 `academy_iron`，Metallic 0.75、Roughness约0.48，无木纹图像节点；两种锁扣都仅用极少量原 `brass`。没有重新生成或改写公共材质、贴图或模型。

## 实际复核

生成脚本使用Blender4.5.17，保存未合批源后导出GLB，再清空临时场景并重新导入GLB，分别测量各根全体求值网格，验证宽、深、高、最低脚底及identity；结果写入manifest。Godot4.7.2也实际导入并重新统计网格包围盒，日志均为`(0.5,0.225,0.5), floor=0`。

独立预览：`art/coffer_preview.gd` / `art/coffer_preview.tscn`。Vulkan Forward+ / GTX1060，55°/-14°，1280×720最终画布，原学院暖/冷灯色与Filmic环境。两种证据已分别打开检查：

- `reports/academy/coffer-close.png`：1.65米正交观察尺寸，检查板缝、立柱、盖框、锁扣、提把和金属/木质差别。
- `reports/academy/coffer-game-scale.png`：10.8米正交观察尺寸，保持原游戏尺度，检查整体箱匣体积和材质区分。画面里两箱约35px宽，木质暖色大面和铁质冷色大面仍可区分；细锁孔与提把细节不应承担唯一识别责任。

首轮铁箱盖仍和木盖一样分为三板，二轮已改为完整金属板和压制面；最终两图已覆盖为二轮。预览首轮退出存在资源清理提示，二轮已先释放预览节点并等待两帧，最终日志无脚本错误或对象泄露。`coffer-preview-err.log`仍有Windows根证书读取、Vulkan注册表层清单、RGB8转RGBA8等环境/兼容提示；未把这些提示隐藏为零错误。

## 视觉边界

新几何修正了旧高箱被Y压扁后薄弱的盖、侧板和角柱，铁箱也不再是木箱材质。固定视角能读出脚凳/矮箱匣体积与材质差异，但实际只有18px支撑高度，细部无法取代整体轮廓。**它本身不解决L5原隔墙遮挡低物件的问题**；正式房间仍需主集成处理局部墙切面并检查入口、导师和物件可见性。

本预览没有运行角色站顶、改材质施法或L5通关。这里只报告几何、材质和实际渲染证据；玩法和完整视觉验收由主工程集成后分别进行。

复建：

```powershell
& D:/ma_less/tools/hd2d/blender/blender-4.5.17-windows-x64/blender.exe -b -P art/coffer_build.py
```

预览（使用独立测试APPDATA，窗口可通过Start-Process -WindowStyle Hidden隐藏）：

```powershell
$env:APPDATA='D:/ma_less/.runtime/appdata'
& D:/ma_less/.godot_bin/Godot_v4.7.2-stable_win64_console.exe --path D:/ma_less/versions/academy-continuous res://art/coffer_preview.tscn
```
