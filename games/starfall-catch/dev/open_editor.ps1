# 打开编辑器（正常开发用这个）
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "_godot.ps1")

$root  = Split-Path -Parent $PSScriptRoot
$godot = Resolve-GodotPath

Write-Host "启动 Godot 编辑器 -> $root" -ForegroundColor Cyan
Start-Process -FilePath $godot -ArgumentList @("--path", "`"$root`"", "--editor")
