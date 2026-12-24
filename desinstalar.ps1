# Desinstalador automatico do MegaMod: devolve o CS 1.6 exatamente como era.
# Remove so os arquivos que o instalador colocou (lista em cstrike\megamod_manifest.txt).
param([string]$Pasta, [switch]$Silencioso)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms

function Aviso([string]$msg, [string]$tipo = 'Information') {
    Write-Host $msg
    if (-not $Silencioso) { [void][System.Windows.Forms.MessageBox]::Show($msg, 'MegaMod CS 1.6', 'OK', $tipo) }
}
function Achar-Cstrike([string]$p) {
    if (-not $p) { return $null }
    $p = $p.Trim().Trim('"').TrimEnd('\')
    if (Test-Path -LiteralPath "$p\cstrike\liblist.gam") { return "$p\cstrike" }
    if (Test-Path -LiteralPath "$p\liblist.gam") { return $p }
    return $null
}

try {
    $cs = Achar-Cstrike $Pasta
    $mem = Join-Path $env:APPDATA 'MegaModCS16\pasta.txt'
    if (-not $cs -and (Test-Path $mem)) { $cs = Achar-Cstrike (Get-Content $mem -Raw) }
    while (-not $cs) {
        if ($Silencioso) { Write-Host "Jogo nao encontrado."; exit 1 }
        [void][System.Windows.Forms.MessageBox]::Show("Escolha a pasta do CS 1.6 onde o MegaMod foi instalado.", 'MegaMod CS 1.6')
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        if ($dlg.ShowDialog() -ne 'OK') { exit 1 }
        $cs = Achar-Cstrike $dlg.SelectedPath
    }

    if (-not $Silencioso) {
        $r = [System.Windows.Forms.MessageBox]::Show("Remover o MegaMod (plugins e mapas extras) de:`n$cs ?", 'MegaMod CS 1.6', 'YesNo', 'Question')
        if ($r -ne 'Yes') { exit 0 }
    }

    $jogo = Split-Path $cs -Parent
    Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($jogo, 'OrdinalIgnoreCase') } | Stop-Process -Force
    Start-Sleep -Seconds 1

    # 1) liblist.gam original
    $lib = "$cs\liblist.gam"
    if (Test-Path "$lib.bak") { Copy-Item "$lib.bak" $lib -Force; Remove-Item "$lib.bak" -Force }
    else { (Get-Content $lib) -replace '^\s*gamedll\s+".*metamod.*"', 'gamedll "dlls\mp.dll"' | Set-Content $lib -Encoding ascii }

    # 2) Arquivos que o instalador colocou
    $manifest = "$cs\megamod_manifest.txt"
    $removidos = 0
    $pastas = New-Object System.Collections.Generic.HashSet[string]
    if (Test-Path $manifest) {
        foreach ($rel in Get-Content $manifest) {
            if (-not $rel -or $rel.Contains('..')) { continue }
            if ($rel.StartsWith('DIR:')) { [void]$pastas.Add((Join-Path $cs $rel.Substring(4))); continue }  # pasta criada pelo instalador
            $alvo = Join-Path $cs $rel
            if (Test-Path -LiteralPath $alvo -PathType Leaf) { Remove-Item -LiteralPath $alvo -Force; $removidos++ }
        }
        Remove-Item $manifest -Force
    }
    # 3) Pastas do AMX Mod X / Metamod (inclui configuracoes e ranking gerados depois)
    foreach ($d in "$cs\addons\amxmodx", "$cs\addons\metamod", "$cs\sound\megamod") {
        if (Test-Path $d) { Remove-Item $d -Recurse -Force }
    }
    # pinturas geradas pelo plugin de skins (os pacotes que voce colocou em megamod_packs ficam)
    if (Test-Path "$cs\models\megamod") { Remove-Item "$cs\models\megamod" -Recurse -Force }
    Get-ChildItem "$cs\models\player" -Directory -Filter 'mm_*' -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '^mm_[a-z]+_(urban|gsg9|sas|gign|terror|leet|arctic|guerilla)$' } | Remove-Item -Recurse -Force
    # teclas que o menu Extras configura: devolve ao padrao do CS
    $cfgJogo = "$cs\config.cfg"
    if (Test-Path $cfgJogo) {
        $padrao = @{ 'f' = 'impulse 100'; 'n' = 'nightvision' }
        $linhas = foreach ($l in Get-Content $cfgJogo) {
            if ($l -match '^\s*bind\s+"?(\w+)"?\s+"(\+hook|\+jetpack|lasermine|megamod_extras|megamod)"') {
                $k = $Matches[1].ToLower()
                if ($padrao.ContainsKey($k)) { "bind `"$k`" `"$($padrao[$k])`"" }   # senao a tecla fica livre
            } else { $l }
        }
        $linhas | Set-Content $cfgJogo -Encoding ascii
    }
    if ((Test-Path "$cs\addons") -and -not (Get-ChildItem "$cs\addons" -Force)) { Remove-Item "$cs\addons" -Force }

    # pastas criadas pelo instalador que ficaram vazias
    $pastas | Sort-Object Length -Descending | Where-Object { (Test-Path -LiteralPath $_) -and -not (Get-ChildItem -LiteralPath $_ -Force) } |
        ForEach-Object { Remove-Item -LiteralPath $_ -Force -ErrorAction SilentlyContinue }

    Remove-Item (Split-Path $mem) -Recurse -Force -ErrorAction SilentlyContinue
    Aviso "MegaMod removido. O jogo voltou ao normal.`n($removidos arquivos removidos)"
}
catch {
    Aviso ("Algo deu errado: " + $_.Exception.Message) 'Error'
    exit 1
}
