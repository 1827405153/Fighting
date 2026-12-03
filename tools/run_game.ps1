# 直接运行游戏（不打开编辑器，快速验证）
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$godot = Join-Path "E:\DSH\DSH Working" "Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"

if (-not (Test-Path $godot)) { throw "找不到 Godot：$godot" }
Write-Host "运行游戏..." -ForegroundColor Cyan
Start-Process -FilePath $godot -ArgumentList @("--path", "`"$root`"")
