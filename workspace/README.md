# 魔咒学

Godot 4 HD-2D 魔法冒险游戏：真实 3D 学院与水工库、2D 像素角色、固定 55° 正交镜头。

当前开发项目为 `versions/academy-continuous`，内容包含序章「魔咒学导论」（12课、3场决斗、自由实验室）和第一章「旧水工库」（8间房）。视觉、手感及完整人工通玩尚未验收，不以脚本通关代替这些结论。

## 运行

- 正常游戏：双击 `run_academy.bat`，或用 Godot 4.7.2 打开 `versions/academy-continuous/project.godot`。
- 独立新档人工试玩：`run_fresh_playtest.bat`（首开新档、后续续档，不覆盖正常进度）。
- 第一章开发入口：`run_chapter1_dev.bat`。序章完成状态是开发准备数据，不是实际通关记录；使用独立开发存档。
- 打包版：解压 `dist/MoZhouXue-Win64-20261202.zip`，双击 `MoZhouXue.exe`；`WaterhallStudy.bat` 打开水轮厅样段。重新打包：`tools/package_academy.ps1`。
- 移动、施法、研究、四个咒语槽、空手、菜单等按键可在游戏设置中查看与调整。

## 开发与验收

- [设计总纲](GAME_DESIGN.md)
- [视觉计划与未通过项](VISUAL_REBUILD_PLAN.md)
- [报告索引](reports/academy/INDEX.md)
- [2026-12-01 问题与整改账本](reports/academy/ISSUES-20261201.md)

自动回归在隐藏/无窗口模式下执行，使用报告目录内独立验证存档：

```powershell
$env:APPDATA="$PWD/.runtime/appdata"
& ./.godot_bin/Godot_v4.7.2-stable_win64_console.exe --headless --path versions/academy-continuous --fixed-fps 60 -- --academy-test
& ./.godot_bin/Godot_v4.7.2-stable_win64_console.exe --headless --path versions/academy-continuous --fixed-fps 60 -- --chapter-test
```

`versions/asset-archive` 是受保护的二维玩法基线；`versions/hd2d-academy` 是独立样板间；根目录横版及 `versions/baselines` 为历史/回退依据。当前规则以 `academy-continuous/scripts` 为准，第一章水工词汇与对象扩展使它与二维基线产生了有意的差异，不能直接用旧文件覆盖。
