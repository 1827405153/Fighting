# 统一解析 Godot 可执行文件路径。
# 优先级：环境变量 GODOT_BIN > 本目录 .godot-path > PATH 中的 godot
# .godot-path 是本机私有配置，已在 .gitignore 中排除，不会提交到仓库。

function Resolve-GodotPath {
    param([switch]$Console)

    $p = $env:GODOT_BIN
    if (-not $p) {
        $cfg = Join-Path $PSScriptRoot ".godot-path"
        if (Test-Path $cfg) { $p = (Get-Content $cfg -Raw).Trim() }
    }
    if (-not $p) {
        $cmd = Get-Command godot, godot4 -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cmd) { $p = $cmd.Source }
    }
    if (-not $p -or -not (Test-Path $p)) {
        throw "找不到 Godot。请设置环境变量 GODOT_BIN，或在 dev/.godot-path 中写入 Godot 可执行文件的完整路径。"
    }

    if ($Console) {
        $dir = Split-Path -Parent $p
        $name = [System.IO.Path]::GetFileNameWithoutExtension($p)
        $candidate = Join-Path $dir ($name + "_console.exe")
        if (Test-Path $candidate) { return $candidate }
    }
    return $p
}
