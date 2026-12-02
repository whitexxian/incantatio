@echo off
cd /d "%~dp0"
set "APPDATA=%~dp0.runtime\appdata"
if not exist ".godot_bin\Godot_v4.7.2-stable_win64.exe" (
  echo Open versions/academy-continuous/project.godot in Godot 4.7.2.
  pause
  exit /b 1
)
if not exist "versions\academy-continuous\.godot\imported" start "" /wait ".godot_bin\Godot_v4.7.2-stable_win64.exe" --headless --path "versions\academy-continuous" --editor --import --quit
start "" ".godot_bin\Godot_v4.7.2-stable_win64.exe" --path "versions\academy-continuous"
