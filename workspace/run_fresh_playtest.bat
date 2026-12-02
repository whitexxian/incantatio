@echo off
cd /d "%~dp0"
rem Separate playtest profile. First launch is a fresh game; later launches continue it.
rem Never resets or writes the normal academy or chapter-development save.
set "APPDATA=%~dp0.runtime\playtest\appdata"
if not exist ".godot_bin\Godot_v4.7.2-stable_win64.exe" exit /b 1
start "" ".godot_bin\Godot_v4.7.2-stable_win64.exe" --path "versions\academy-continuous"
