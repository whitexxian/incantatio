<# 魔咒学 Windows build.
   Exports versions/academy-continuous with the Godot 4.7.2 release template, adds the
   art side pack, launchers and notes, smoke-tests the exported exe and zips the result.
   Run from the repository root:  powershell -ExecutionPolicy Bypass -File tools\package_academy.ps1 #>
param([string]$Stamp = (Get-Date -Format 'yyyyMMdd'), [switch]$ReuseExport)
# Godot prints warnings on stderr; results are checked explicitly instead.
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'versions\academy-continuous'
$godot = Join-Path $root '.godot_bin\Godot_v4.7.2-stable_win64_console.exe'
$name = "MoZhouXue-Win64-$Stamp"
$stage = Join-Path $root "dist\$name"
$env:APPDATA = Join-Path $root '.runtime\appdata'

if ((Test-Path $stage) -and -not $ReuseExport) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force $stage | Out-Null
$exe = Join-Path $stage 'MoZhouXue.exe'

if (-not ($ReuseExport -and (Test-Path $exe))) { & $godot --headless --path $project --export-release 'Windows Desktop' $exe *> (Join-Path $root "dist\$name-export.log") }
if (-not (Test-Path $exe) -or -not (Test-Path (Join-Path $stage 'MoZhouXue.pck'))) { throw 'Export failed; see export log.' }
& $godot --headless --path $project --script res://tools/pack_art.gd -- (Join-Path $stage 'art.pck') *> (Join-Path $root "dist\$name-artpack.log")
if (-not (Test-Path (Join-Path $stage 'art.pck'))) { throw 'art.pck failed.' }

foreach ($file in 'Godot-LICENSE.txt','Godot-COPYRIGHT.txt') {
    Copy-Item (Join-Path $root "dist\package-tools\$file") $stage
}
$fonts = Join-Path $project 'assets\fonts'
if (Test-Path (Join-Path $fonts 'sources.json')) { Copy-Item (Join-Path $fonts 'sources.json') (Join-Path $stage 'font-sources.json') }
$ascii = [Text.Encoding]::ASCII
[IO.File]::WriteAllText((Join-Path $stage 'WaterhallStudy.bat'), "@echo off`r`ncd /d `"%~dp0`"`r`nstart `"`" MoZhouXue.exe -- --waterhall`r`n", $ascii)
[IO.File]::WriteAllText((Join-Path $stage 'Chapter1-Dev.bat'), "@echo off`r`ncd /d `"%~dp0`"`r`nstart `"`" MoZhouXue.exe -- --chapter1`r`n", $ascii)
Copy-Item (Join-Path $PSScriptRoot 'package_readme.txt') (Join-Path $stage '说明.txt')

# Smoke test of the exported build itself: main game and the hall study must start
# without script errors. The exported exe writes its own log under the user folder.
$smoke = Join-Path $root "dist\$name-smoke"
New-Item -ItemType Directory -Force $smoke | Out-Null
foreach ($run in @(@{n='main';a=@('--quit-after','400')}, @{n='waterhall';a=@('--quit-after','400','--','--waterhall')}, @{n='chapter1';a=@('--quit-after','400','--','--chapter1')})) {
    $p = Start-Process -FilePath $exe -ArgumentList (@('--position','3000,3000','--log-file',(Join-Path $smoke "$($run.n).log")) + $run.a) -PassThru -WindowStyle Hidden
    if (-not $p.WaitForExit(180000)) { Stop-Process -Id $p.Id; throw "Smoke $($run.n) timed out" }
    $log = Get-Content (Join-Path $smoke "$($run.n).log") -ErrorAction SilentlyContinue
    $bad = $log | Select-String 'ERROR|Failed to load|Parse Error|Can.t open'
    if ($bad) { $bad | Select-Object -First 8 | ForEach-Object { Write-Host $_.Line }; throw "Smoke $($run.n) reported errors" }
    Write-Host "SMOKE $($run.n) ok"
}

$zip = Join-Path $root "dist\$name.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path $stage -DestinationPath $zip -CompressionLevel Optimal
$items = Get-ChildItem $stage | Select-Object Name, Length
$items | Format-Table -AutoSize | Out-String | Write-Host
Write-Host ("PACKAGE {0} {1:N0} bytes" -f $zip, (Get-Item $zip).Length)
