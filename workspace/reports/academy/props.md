# 连续学院交互物件模块

实际生成与导出：Blender 4.5.17 LTS 后台CLI，未显示窗口。

- 源：versions/hd2d-academy/art/build_academy_props.py
- 可编辑：art/academy_props.blend（每个根的构件仍单独可编辑）
- 运行：assets/models/academy_props.glb（16个独立语义根、51个根/材质合批、82740三角形）
- 字典：art/academy_props_manifest.json，含逐模块实际包围盒/部件数/三角形/原点和验证哈希。
- 实际Eevee预览：reports/academy/props-preview.png。预览台/镜头/灯仅在导出后临时创建，
  不包含于GLB或可编辑源。预览是尺寸微调前画面；最终书厚/球径及所有底部锚点已校正。

模块名：Crate、Book、StoneCube、IceCube、IronSphere、WoodSphere、StoneSphere、Barrier、
TargetDummy、IronDummy、Rope、Brazier、ReturnTray、Plate、Gate、Crystal。

米制，Blender Z-up，glTF自动转Godot Y-up。全部语义根identity transform、local origin
(0,0,0)、可见最低点z=0，适合由模型height/80驱动垂直位置。物件模板在源中彼此重叠，
查看时选择对应根及子节点隔离；不是已经摆成学院场景。GLB可按根实例化。

箱子有真实板条/角柱/斜撑/铆钉；书有页层/书脊/角件/锁扣；冰块有半透明倒角壳与内部
裂面；球有实物箍圈与铆钉；靶人有头/肩/十字臂/台座/胸靶；绳子由三股螺旋曲线构成；
火盆有三脚和碗；归还盘/压力板有嵌件与连续边框；门栅有活动框/栏杆/锁结构。

材质沿用已有common.py的实际材质/打包PNG，仅局部增加铁和冰材质，不重写共享贴图。
没有下载外部资产或引入旧AI环境。GLB解析验证16根identity、所有贴图嵌入、ice alphaMode
确实为BLEND；透明排序与实际Godot整景遮挡仍需集成检查，不把Eevee预览当作游戏验收。

尺寸以manifest实际值为准：Book .357×.25×.07m；球约.30m；两靶人高1.20m；Gate
1.5×.213×2.3m。少量结构装饰超出名义尺寸几毫米（书扣、裂纹、托盘螺帽），不要按名义
尺寸做严格视觉裁切。绳包含端部曲线的高度约.664m，最低点已归零。

执行：blender -b --factory-startup --python-exit-code 1 --python
versions/hd2d-academy/art/build_academy_props.py，可选 `-- --preview`。
