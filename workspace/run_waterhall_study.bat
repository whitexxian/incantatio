@echo off
cd /d "%~dp0"
set "APPDATA=%~dp0.runtime\waterhall-study"
if not exist "versions\academy-continuous\.godot\imported" start "" /wait ".godot_bin\Godot_v4.7.2-stable_win64.exe" --headless --path "versions\academy-continuous" --editor --import --quit
start "" ".godot_bin\Godot_v4.7.2-stable_win64.exe" --path "versions\academy-continuous" res://academy/waterhall_slice.tscn
