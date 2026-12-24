# Instalador automatico do MegaMod para Counter-Strike 1.6
# Instala: Metamod + AMX Mod X 1.9 + MegaMod + mapas extras.
# Nao sobrescreve nenhum arquivo do jogo; tudo que copia fica anotado
# em cstrike\megamod_manifest.txt para a desinstalacao remover certinho.
param([string]$Pasta, [switch]$Silencioso)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
$aqui = Split-Path -Parent $MyInvocation.MyCommand.Path
$pkg  = Join-Path $aqui 'arquivos'

function Aviso([string]$msg, [string]$tipo = 'Information') {
    Write-Host $msg
    if (-not $Silencioso) { [void][System.Windows.Forms.MessageBox]::Show($msg, 'MegaMod CS 1.6', 'OK', $tipo) }
}
function Pergunta([string]$msg) {
    if ($Silencioso) { return $true }
    return ([System.Windows.Forms.MessageBox]::Show($msg, 'MegaMod CS 1.6', 'YesNo', 'Question') -eq 'Yes')
}
function Achar-Cstrike([string]$p) {
    if (-not $p) { return $null }
    $p = $p.Trim('"').TrimEnd('\')
    if (Test-Path -LiteralPath "$p\cstrike\liblist.gam") { return "$p\cstrike" }
    if (Test-Path -LiteralPath "$p\liblist.gam") { return $p }
    return $null
}

try {
    if (-not (Test-Path "$pkg\addons\metamod\dlls\metamod.dll")) {
        Aviso "A pasta 'arquivos' esta faltando ao lado do instalar.bat. Copie a pasta MegaMod-CS16 inteira." 'Error'; exit 1
    }

    # ---------- 0) Mapas (baixa sozinho se a pasta veio sem eles, ex.: copia do GitHub) ----------
    if (-not (Get-ChildItem "$pkg\maps" -Filter *.bsp -ErrorAction SilentlyContinue)) {
        Write-Host "Baixando os mapas extras do GameBanana (so na primeira vez, ~200 MB)..." -ForegroundColor Cyan
        try { & (Join-Path $aqui 'baixar-mapas.ps1') }
        catch { Write-Host "Nao deu para baixar os mapas agora (sem internet?). Instalando sem eles." -ForegroundColor Yellow }
    }

    # vozes de anuncio (rapido; so baixa as que faltarem)
    try { & (Join-Path $aqui 'baixar-sons.ps1') }
    catch { Write-Host "Nao deu para baixar as vozes agora. O jogo usa os sons padrao no lugar." -ForegroundColor Yellow }

    # ---------- 0b) Recompilar plugins se o codigo for mais novo que o .amxx ----------
    try { & (Join-Path $aqui 'compilar.ps1') -SoSeMudou -SemJogo | Out-Host }
    catch { Write-Host "Nao deu para recompilar; usando os plugins ja compilados." -ForegroundColor Yellow }

    # ---------- 1) Achar o jogo ----------
    $cs = Achar-Cstrike $Pasta
    if (-not $cs) {
        Write-Host "Procurando o Counter-Strike 1.6 neste PC..."
        $achados = New-Object System.Collections.Generic.List[string]
        # Steam (registro)
        foreach ($k in 'HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam') {
            $sp = (Get-ItemProperty $k -ErrorAction SilentlyContinue).SteamPath
            if (-not $sp) { $sp = (Get-ItemProperty $k -ErrorAction SilentlyContinue).InstallPath }
            if ($sp) { $c = Achar-Cstrike "$sp\steamapps\common\Half-Life"; if ($c) { $achados.Add($c) } }
        }
        # Busca em todos os discos (ate 4 niveis, ignorando pastas do sistema)
        $pular = 'Windows|\$Recycle|System Volume|ProgramData|AppData|node_modules|\.git'
        foreach ($raiz in (Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Free -ne $null }).Root) {
            $fila = New-Object System.Collections.Generic.Queue[object]
            $fila.Enqueue(@($raiz, 0))
            while ($fila.Count) {
                $item = $fila.Dequeue(); $dir = $item[0]; $nivel = $item[1]
                if (Test-Path -LiteralPath "$dir\cstrike\liblist.gam") { $achados.Add("$($dir.TrimEnd('\'))\cstrike"); continue }
                if ($nivel -ge 4) { continue }
                Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue |
                    Where-Object { $_.Name -notmatch $pular } |
                    ForEach-Object { $fila.Enqueue(@($_.FullName, $nivel + 1)) }
            }
        }
        $achados = @($achados | Select-Object -Unique)
        if ($achados.Count -eq 1) { $cs = $achados[0] }
        elseif ($achados.Count -gt 1) {
            # janela para escolher
            $f = New-Object System.Windows.Forms.Form
            $f.Text = 'Qual Counter-Strike instalar?'; $f.Width = 640; $f.Height = 300; $f.StartPosition = 'CenterScreen'
            $lb = New-Object System.Windows.Forms.ListBox; $lb.Dock = 'Fill'; $lb.Font = New-Object System.Drawing.Font('Segoe UI', 11)
            $achados | ForEach-Object { [void]$lb.Items.Add($_) }; $lb.SelectedIndex = 0
            $ok = New-Object System.Windows.Forms.Button; $ok.Text = 'Instalar neste'; $ok.Dock = 'Bottom'; $ok.Height = 40
            $ok.Add_Click({ $f.DialogResult = 'OK'; $f.Close() })
            $f.Controls.Add($lb); $f.Controls.Add($ok)
            if ($f.ShowDialog() -eq 'OK') { $cs = $lb.SelectedItem }
        }
    }
    while (-not $cs) {
        if ($Silencioso) { Write-Host "Jogo nao encontrado."; exit 1 }
        [void][System.Windows.Forms.MessageBox]::Show("Nao achei o CS 1.6 automaticamente.`nNa proxima janela, escolha a pasta do jogo (a que tem a pasta 'cstrike' dentro).", 'MegaMod CS 1.6')
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        $dlg.Description = "Escolha a pasta do Counter-Strike 1.6"
        if ($dlg.ShowDialog() -ne 'OK') { Aviso "Instalacao cancelada."; exit 1 }
        $cs = Achar-Cstrike $dlg.SelectedPath
        if (-not $cs) { [void][System.Windows.Forms.MessageBox]::Show("Essa pasta nao e do CS 1.6 (nao tem cstrike\liblist.gam). Tente de novo.", 'MegaMod CS 1.6', 'OK', 'Warning') }
    }
    $jogo = Split-Path $cs -Parent
    Write-Host "Jogo: $cs" -ForegroundColor Green

    # ---------- 2) Fechar o jogo se estiver aberto ----------
    $abertos = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($jogo, 'OrdinalIgnoreCase') }
    if ($abertos) {
        if (-not (Pergunta "O jogo esta aberto. Posso fechar para instalar?")) { Aviso "Feche o jogo e rode o instalador de novo."; exit 1 }
        $abertos | Stop-Process -Force; Start-Sleep -Seconds 2
    }

    # ---------- 3) Backup do liblist.gam ----------
    $lib = "$cs\liblist.gam"
    if (-not (Test-Path "$lib.bak") -and -not ((Get-Content $lib) -match 'metamod')) { Copy-Item $lib "$lib.bak" }

    # ---------- 4) Copiar arquivos ----------
    $manifest = "$cs\megamod_manifest.txt"
    $lista = New-Object System.Collections.Generic.HashSet[string]
    if (Test-Path $manifest) { Get-Content $manifest | ForEach-Object { [void]$lista.Add($_) } }
    $preservar = 'megamod_save.txt','megamod_rank.txt','megamod_bots.txt','megamod_extras_save.txt','megamod_plus_save.txt','megamod_arena_save.txt','megamod_missoes.txt','megamod_arena_progresso.txt','megamod_historico.txt','megamod_records.txt','megamod_pro_save.txt','megamod_maestria.txt','megamod_skins_save.txt'
    $novos = 0; $mapas = 0

    foreach ($f in Get-ChildItem $pkg -Recurse -File) {
        $rel = $f.FullName.Substring($pkg.Length + 1)
        $dest = Join-Path $cs $rel
        $existe = Test-Path -LiteralPath $dest
        $nosso = $rel.StartsWith('addons\', 'OrdinalIgnoreCase')
        if ($existe -and -not $nosso) { continue }                 # nunca sobrescreve arquivo do jogo
        if ($existe -and ($preservar -contains $f.Name)) { continue } # mantem configuracao do usuario
        # anota as pastas que o instalador criou (so essas a desinstalacao pode apagar)
        $d = Split-Path $dest
        while ($d.Length -gt $cs.Length -and -not (Test-Path -LiteralPath $d)) {
            [void]$lista.Add('DIR:' + $d.Substring($cs.Length + 1)); $d = Split-Path $d
        }
        New-Item -ItemType Directory (Split-Path $dest) -Force | Out-Null
        Copy-Item -LiteralPath $f.FullName $dest -Force
        if (-not $existe) { [void]$lista.Add($rel); $novos++; if ($rel -like 'maps\*.bsp') { $mapas++ } }
    }
    $lista | Sort-Object | Set-Content $manifest -Encoding utf8

    # ---------- 5) Ligar o Metamod ----------
    $txt = Get-Content $lib
    if (-not ($txt -match 'metamod')) {
        $txt = $txt -replace '^\s*gamedll\s+".*"', 'gamedll "addons\metamod\dlls\metamod.dll"'
        $txt | Set-Content $lib -Encoding ascii
    }
    Set-Content "$cs\addons\metamod\plugins.ini" 'win32 addons\amxmodx\dlls\amxmodx_mm.dll' -Encoding ascii

    # lembra onde instalou (para o desinstalar.bat achar sozinho)
    $mem = Join-Path $env:APPDATA 'MegaModCS16'
    New-Item -ItemType Directory $mem -Force | Out-Null
    Set-Content "$mem\pasta.txt" $cs -Encoding utf8

    $totalMapas = (Get-ChildItem "$cs\maps" -Filter *.bsp).Count
    Aviso ("MegaMod instalado com sucesso!`n`nPasta: $cs`nMapas novos: $mapas (total no jogo: $totalMapas)`n`n" +
           "Como usar: abra o jogo > Novo Jogo (com bots) > digite /menu no chat.`n" +
           "Para remover: desinstalar.bat")
}
catch {
    Aviso ("Algo deu errado na instalacao:`n`n" + $_.Exception.Message + "`n`nNada do jogo foi apagado. Tente rodar instalar.bat de novo.") 'Error'
    exit 1
}
