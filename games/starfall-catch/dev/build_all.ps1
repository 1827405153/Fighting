# 导出 Windows exe 和 Web(HTML5) 两个版本
# 前置条件：已安装 Godot 4.7.2 导出模板（编辑器 Editor > Manage Export Templates）
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "_godot.ps1")

$root   = Split-Path -Parent $PSScriptRoot
$godot  = Resolve-GodotPath -Console
$winOut = Join-Path $root "build\windows"
$webOut = Join-Path $root "build\web"

New-Item -ItemType Directory -Force -Path $winOut, $webOut | Out-Null

Write-Host "==> 导出 Windows Desktop" -ForegroundColor Cyan
& $godot --headless --path "$root" --export-release "Windows Desktop" (Join-Path $winOut "StarfallCatch.exe")
if ($LASTEXITCODE -ne 0) { throw "Windows 导出失败（exit $LASTEXITCODE）" }

Write-Host "==> 导出 Web" -ForegroundColor Cyan
& $godot --headless --path "$root" --export-release "Web" (Join-Path $webOut "index.html")
if ($LASTEXITCODE -ne 0) { throw "Web 导出失败（exit $LASTEXITCODE）" }

Write-Host "`n完成：" -ForegroundColor Green
Get-ChildItem $winOut, $webOut -File |
    Select-Object @{n='产物';e={$_.FullName}}, @{n='MB';e={[math]::Round($_.Length/1MB,2)}} |
    Format-Table -AutoSize
