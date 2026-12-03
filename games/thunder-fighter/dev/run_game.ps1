# 直接运行游戏（不打开编辑器，快速验证）
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "_godot.ps1")

$root  = Split-Path -Parent $PSScriptRoot
$godot = Resolve-GodotPath

Write-Host "运行游戏 -> $root" -ForegroundColor Cyan
Start-Process -FilePath $godot -ArgumentList @("--path", "`"$root`"")
