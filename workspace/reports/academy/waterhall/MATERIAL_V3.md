# 水轮厅 V3 材质与共面修复

2026-12-02。只改建筑独占源、GLB与manifest；没有修改Root view/world，没有生成图片或增加场景摆件。**材质交付完成不代表建筑/视觉验收通过。**

## 实机诊断

检查了Root的真实Godot截图 `runtime/machine-floor.png`、`west-entry.png`、`S2-stair.png`。主要问题是冷灰墙面、白亮柱面、放大的地砖网格及横向闪烁条纹；外梯周边仍是虚空。

GLB检查证明原材质不是整套PBR导出失败：原stone/wood颜色与法线贴图在GLB中，pump_stone/pump_cut原本就是常数颜色、标量粗糙度和既有石材法线。缺颜色纹理属于原材质配置，不是导出器把颜色图吞了。

更明显的横纹有几何原因：`floor_region()` 中楼板顶面与地砖顶面都位于同一height，采用不同材质，在Godot发生深度争夺。不能靠换同色材质掩盖。

## 一轮有对照的修正

- 墙、切石、地面、基础、屋面继续使用已有stone/stone_light/stone_dark颜色与法线PNG，只增加标准材质因子、粗糙度和较弱法线强度。柱面明暗反差降低，石材UV为3次/米，减少原大尺度波纹。
- 取消被地砖覆盖的楼板顶面渲染，保留实体顶点、边缘和碰撞；未覆盖的真实勾缝区域保留向上的顶面。没有抬高地砖、改走面、降墙或改台阶。
- S2南侧挡墙及coping归入独立 `Wall_S2Lower_South` 前景语义组，墙仍高2.1m。Root需按整个局部语义组联动切墙和coping；逐材质ray仍可能留下悬浮横带，独立评审已经指出。

一次导出自检抓到旧 `ShaderNodeMixRGB` 乘色节点在本机Blender4.5 glTF导出时保留图片、丢弃颜色因子。随后按本机glTF导出源码支持的新版 `ShaderNodeMix/RGBA/MULTIPLY` 修正，最终直接检查GLB，确认6套新材质均含颜色贴图、颜色因子和法线强度，粗糙度按预期导出。

## 导出与玩法几何检查

证据：`material-v3-verification.json`，所有检查为true。

- 22个surfaces、S2楼梯路径、244个collider的id/center/size/kind/conditional、全部孔洞与锚点，均与V2完全相等。
- GLB的10张嵌入PNG逐字节等于现有 `assets/textures` PNG，未新建或烘焙图片。
- 只调整材质/UV、获准的共面渲染面清理，以及S2南挡墙的遮挡分组。各高度和碰撞几何保持。

## 对照文件与保留问题

Blender同机位对照：`v2-exterior.png` / `v3-exterior.png`、`v2-cutaway.png` / `v3-cutaway.png`、`v2-play-scale.png` / `v3-play-scale.png`。它们用于检查材质与渲染面，不冒充Godot可玩截图。Root负责实际GPU重拍与角色/目标可读性复核。

V2回退源：`art/waterhall-v2.blend`；V2 GLB备份：本目录 `waterhall-v2-before-material.glb`。当前可重建源：`art/waterhall_build.py`；当前模型：`art/waterhall.blend` / `assets/models/waterhall.glb`；当前接口：`art/waterhall_manifest.json`。

仍未解决：外梯缺场地与地面背景；大墙几何仍宽平，不能靠贴图宣称建筑完成；上廊整板/栏杆层级切除仍需Root局部语义遮挡复核；S2南墙coping须联动切除。测试通过和贴图确实导出均不关闭这些视觉问题。
