# 同步 shared/ 到各游戏工程 / Sync shared modules into game projects
#
# 用法 / Usage:
#   tools\sync_shared.cmd
#   或 powershell -ExecutionPolicy Bypass -File tools\sync_shared.ps1
#
# 规则：shared/<file>.gd 会被复制到 games/<game>/scripts/shared/<file>.gd。
# CI 会校验副本与源文件一致（check_shared.py）。

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$shared = Join-Path $root "shared"
$games = Join-Path $root "games"

if (-not (Test-Path $shared)) { throw "找不到 shared 目录：$shared" }
if (-not (Test-Path $games)) { throw "找不到 games 目录：$games" }

$sources = Get-ChildItem $shared -Filter *.gd -File
if ($sources.Count -eq 0) {
    Write-Host "shared/ 下没有 .gd 文件，跳过。" -ForegroundColor Yellow
    exit 0
}

foreach ($game in Get-ChildItem $games -Directory) {
    $projectFile = Join-Path $game.FullName "project.godot"
    if (-not (Test-Path $projectFile)) { continue }

    $target = Join-Path $game.FullName "scripts\shared"
    New-Item -ItemType Directory -Force -Path $target | Out-Null

    foreach ($src in $sources) {
        Copy-Item $src.FullName (Join-Path $target $src.Name) -Force
        Write-Host ("  {0} -> {1}" -f $src.Name, $game.Name) -ForegroundColor Cyan
    }
}

Write-Host "`n完成：shared 模块已同步到所有游戏。" -ForegroundColor Green
