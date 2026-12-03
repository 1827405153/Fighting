# 导出 Windows exe 和 Web(HTML5) 两个版本
# 前置条件：编辑器里 Editor > Manage Export Templates 已下载安装 4.7.2 模板
$ErrorActionPreference = "Stop"

$root   = Split-Path -Parent $PSScriptRoot
$godot  = Join-Path "E:\DSH\DSH Working" "Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
$winOut = Join-Path $root "build\windows"
$webOut = Join-Path $root "build\web"

if (-not (Test-Path $godot)) { throw "找不到 Godot console exe：$godot" }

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
