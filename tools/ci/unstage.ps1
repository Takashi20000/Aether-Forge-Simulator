# Tirar do staging os dois zips grandes de refs e garanti-los no .gitignore.
# Uso: powershell -ExecutionPolicy Bypass -File tools/ci/unstage.ps1
$raiz = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Push-Location $raiz
try {
    & git restore --staged assets/refs-3d/refs.zip assets/refs-3d-nobg/ref_lote2.zip 2>$null
    & git restore --staged --worktree=false -- assets/raw_glb assets/rigged_fbx assets/archive_test debug_screenshots .opencode 2>$null

    $ignorar = @("assets/refs-3d/refs.zip", "assets/refs-3d-nobg/ref_lote2.zip", "assets/ref_lote2.zip")
    $gitignore = Join-Path $raiz ".gitignore"
    $atual = if (Test-Path $gitignore) { Get-Content $gitignore } else { @() }
    $faltando = @()
    foreach ($linha in $ignorar) {
        if ($atual -notcontains $linha) { $faltando += $linha }
    }
    if ($faltando.Count -gt 0) {
        Add-Content -Path $gitignore -Value "" -Encoding UTF8
        Add-Content -Path $gitignore -Value "# Zips grandes de referencias (lote 2)" -Encoding UTF8
        foreach ($linha in $faltando) {
            Add-Content -Path $gitignore -Value $linha -Encoding UTF8
        }
        Write-Output ("GITIGNORE +" + ($faltando -join ", "))
    } else {
        Write-Output "GITIGNORE ja contem os zips"
    }

    Write-Output "--- git status (tracked) ---"
    & git status --short --untracked-files=no
} finally {
    Pop-Location
}
