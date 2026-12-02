# 魔咒学 · Incantatio

Godot 4.7.2 的 HD-2D 魔法冒险游戏。本仓库是当前开发工程（原路径 `versions/academy-continuous`）。

## 克隆后继续开发

工程里的测试、截图和美术脚本按「工程位于 `<根目录>/versions/academy-continuous`」的结构读写上两级目录，所以请按下面的位置摆放：

```powershell
# 1. 克隆到 versions/academy-continuous（根目录名随意，这里用 ma_less）
git clone https://github.com/whitexxian/incantatio.git ma_less/versions/academy-continuous

# 2. 把 workspace/ 里的内容复制到根目录
Copy-Item ma_less/versions/academy-continuous/workspace/* ma_less/ -Recurse -Force
```

摆好之后的结构：

```text
ma_less/
├─ README.md  GAME_DESIGN.md  VISUAL_REBUILD_PLAN.md  AGENTS.md
├─ run_academy.bat  run_chapter1_dev.bat  run_fresh_playtest.bat  run_waterhall_study.bat
├─ tools/package_academy.ps1        打包脚本
├─ reports/academy/                 测试读取的数据（course_manifest.json 等）与验收文档
├─ .godot_bin/                      自行放入 Godot 4.7.2（见下）
└─ versions/academy-continuous/     本仓库
```

3. 准备引擎：下载 Godot 4.7.2 stable (win64)，把 `Godot_v4.7.2-stable_win64.exe` 和 `Godot_v4.7.2-stable_win64_console.exe` 放进 `ma_less/.godot_bin/`。之后双击 `run_academy.bat` 即可运行；首次启动会自动导入资源。也可以直接用 Godot 打开 `versions/academy-continuous/project.godot`。

只想打开工程看一看、改改玩法代码，可以跳过第 2 步；回归测试和截图脚本需要第 2 步。

## 回归测试

在根目录（`ma_less/`）执行：

```powershell
$env:APPDATA="$PWD/.runtime/appdata"
& ./.godot_bin/Godot_v4.7.2-stable_win64_console.exe --headless --path versions/academy-continuous --fixed-fps 60 -- --academy-test
& ./.godot_bin/Godot_v4.7.2-stable_win64_console.exe --headless --path versions/academy-continuous --fixed-fps 60 -- --chapter-test
```

## 仓库里有什么、没有什么

| 内容 | 状态 |
| --- | --- |
| 全部脚本、场景、运行时资源（`assets/`、`scenes/`、`art/rooms/*-layout.json`） | 已包含 |
| 可编辑的建模源文件 `art/*.blend` 及生成它们的 `art/*.py` | 已包含 |
| 设计文档、启动脚本、打包脚本、测试数据 | 在 `workspace/` |
| `art/rooms/*.glb`、`art/rooms/*.blend` | 未包含。由游戏导出布局、再经 `art/render_rooms.py` 生成，运行时不读取 |
| 报告里的截图与渲染图 | 未包含。运行测试和截图脚本会重新生成 |
| Godot 引擎、导出模板、打包产物 | 未包含 |

修改模型需要 Blender 4.5（以 `blender -b --factory-startup -P art/<脚本>.py` 运行构建脚本）。重新打包需要 Godot 4.7.2 的 Windows 导出模板，以及 `dist/package-tools/` 下的 `Godot-LICENSE.txt`、`Godot-COPYRIGHT.txt`（随 Godot 发行包提供）。

`workspace/` 目录带有 `.gdignore`，Godot 不会导入其中的文件。详细的设计与验收说明见 `workspace/README.md` 和 `workspace/GAME_DESIGN.md`。
