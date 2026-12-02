# 原始资源与使用范围

建筑、地板和家具主体使用 **Super Retro World – Interior Pack** 的 `atlas_16x.png`，保留项目专属暹罗猫和导师原图。该原始图集未重绘或重新上色；AtlasTexture 和 TileSet 引用原图区域。游戏另外使用下文列明的专属原生像素补充与 UI，不能把整幅画面宣称为“仅使用素材包原图”。

- 作者：Gif / Jeff。
- 原始下载页：https://farm-animal.itch.io/interior-pack
- 授权：网页列明允许商业与非商业游戏使用、修改；不允许直接再分发原始资产、宣称原创及用于 NFT/metaverse/AI 项目。游戏中署名 Gif。核查日期：2026-11-24。
- 原始文件：`versions/topdown/art_source/specified-packs/SuperRetroWorld_InteriorPack_Full`（原包保留）。
- 运行副本：`assets/interiors/retro/atlas_16x.png`。
- 准确裁切、用途、碰撞、渲染层：项目根目录 `tileset_manifest.json`。
- 作者附带 Unity 切片：原包 `unity/tile_palette.unitypackage`；桌子九格核对结果见 `reports/semantic-audit/table-slices.json`。嵌入 PNG 与现用原图哈希一致。
- 原包示例：`every_packs_screenshots/screenshot (2).png`。

另外两套用户素材均保留原包。本轮不混用：

- DLAcafurniturePack：用户确认来自 itch.io，但尚无精确页面或包内许可证，不能认定已核实商用授权；建筑模板连接方式未确认。
- Pixel Interiors：来源 https://dreamypixelart.itch.io/pixel-art-interiors ，保留页面商业使用及禁止生成式 AI 用途等条件；当前缺少匹配建筑模块，未用于本轮正式场景。

审查目录中的预览图仅用于查看原素材和切片验证，不作为游戏美术资产导入。

## 项目专属补充与 2026-11-27 实验样板

- `assets/interiors/academy/props.png`：项目已有的原生像素补充，源文件 `pixel-art/academy-additions/build.py`，实际调用 `pixel-art-studio` 的 Sprite API；不是原作者素材，也不是 ImageGen 产物。包括材质/形体、接触阴影、石座和特效精灵。各帧见相邻 `manifest.json`，生成记录见源目录 `provenance.json`。
- 旧 `weight.tres` 错切了原图高脚器皿的上半部。现改为上述图集中完整的 `sphaera_lapis` `[64,64,32,32]`。物理形体、材质、锚定与咒语规则不变；原始错误切片在资源字典中保留为已否决记录。
- 旧 `book.tres` 是立式账簿展示架右下角的一片书页，并非独立书本。现使用原图中单独蓝色书籍的完整精灵：原图区域 `[338,38,16,16]`，非透明内容边界 `[341,41,9,11]`。光标拾取范围对应可见书本，物理碰撞仍采用原有逻辑尺寸。
- `assets/ui/academy/ui.png` 与 `assets/ui/runes/alphabet.png`：已有 UI/卢恩，源文件分别在 `pixel-art/ui-rebuild` 和 `pixel-art/rune-alphabet`，由本地像素技能制作，不是室内素材包资源。
- `assets/ui/benchmark/skin.png` 与 `runes.png`：独立样板的简洁皮肤与组合咒印部件，由已安装 `pixel-art-ui` 的 native 后端从 `pixel-art/benchmark-ui` 的规范生成，保留 spec、预览、源代码。咒印是动作/目标/结果或参照的摘要，尚未完整表示所有复杂语法。
- 新增原图切片、坐标、用途与复核证据见 `tileset_manifest.json`；家具边界检查见 `tools/audit_sprite_regions.py`。该检查只能提示截断风险，不能自动推断图片用途；相邻精灵接触的两处保留了人工例外说明。
- 实验场景为 `scenes/composition/archive_d.tscn` 与 `east_hall.tscn`。正式档案室/走廊布局尚未被它们替换。视觉评审和实际截图见 `reports/composition/REVIEW.md`。
