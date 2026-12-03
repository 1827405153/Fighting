# 导出 Windows 单文件 exe（PCK 内嵌，双击即玩）
# 前置条件：已安装 Godot 4.7.2 导出模板（编辑器 Editor > Manage Export Templates）
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "_godot.ps1")

$root  = Split-Path -Parent $PSScriptRoot
$godot = Resolve-GodotPath -Console
$out   = Join-Path $root "build\windows"

New-Item -ItemType Directory -Force -Path $out | Out-Null

Write-Host "==> 导出 Windows Desktop" -ForegroundColor Cyan
& $godot --headless --path "$root" --export-release "Windows Desktop" (Join-Path $out "ThunderFighter.exe")
if ($LASTEXITCODE -ne 0) { throw "导出失败（exit $LASTEXITCODE）" }

Write-Host "`n完成：" -ForegroundColor Green
Get-ChildItem $out -File |
    Select-Object @{n='产物';e={$_.FullName}}, @{n='MB';e={[math]::Round($_.Length/1MB,2)}} |
    Format-Table -AutoSize
