@echo off
rem Isolated development save; first launch loads real automated prologue completion snapshots.
cd /d "%~dp0"
set "APPDATA=%~dp0.runtime\appdata"
start "" ".godot_bin\Godot_v4.7.2-stable_win64.exe" --path "versions\academy-continuous" -- --chapter1
