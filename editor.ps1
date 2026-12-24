# Editor do MegaMod: liga/desliga tudo antes de abrir o jogo.
# Le os nomes direto do codigo dos plugins e grava os mesmos arquivos que o jogo usa.
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

function Msg($t) { [void][System.Windows.Forms.MessageBox]::Show($t, 'Editor MegaMod') }

$mem = Join-Path $env:APPDATA 'MegaModCS16\pasta.txt'
$cs = if (Test-Path $mem) { (Get-Content $mem -Raw).Trim() } else { $null }
if (-not $cs -or -not (Test-Path "$cs\addons\amxmodx\configs")) { Msg "O MegaMod ainda nao esta instalado. Rode instalar.bat primeiro."; exit 1 }
$cfg = "$cs\addons\amxmodx\configs"
$scr = "$cs\addons\amxmodx\scripting"

# pega as strings de um array do .sma:  new const Nome[...][] = { "a", "b" }
function Ler-Nomes([string]$sma, [string]$arr) {
    $txt = Get-Content "$scr\$sma" -Raw -ErrorAction SilentlyContinue
    if (-not $txt) { return @() }
    $m = [regex]::Match($txt, "new const $arr\[[^\]]*\]\[\]\s*=\s*\{(.*?)\}", 'Singleline')
    if (-not $m.Success) { return @() }
    return @([regex]::Matches($m.Groups[1].Value, '"((?:[^"\\]|\\.)*)"') | ForEach-Object { $_.Groups[1].Value })
}
function Padrao([string]$sma, [string]$arr) {
    $txt = Get-Content "$scr\$sma" -Raw -ErrorAction SilentlyContinue
    $m = [regex]::Match($txt, "new const bool:$arr\[[^\]]*\]\s*=\s*\{(.*?)\}", 'Singleline')
    if (-not $m.Success) { return @() }
    return @([regex]::Matches($m.Groups[1].Value, 'true|false') | ForEach-Object { $_.Value -eq 'true' })
}

# plugin: arquivo .sma, array de nomes, array de padroes, arquivo salvo, quantos campos antes dos bits
$plugins = @(
    @{ Aba = 'Principal'; Sma = 'megamod.sma';        Nomes = 'FeatName'; Pad = 'FeatDefault'; Save = 'megamod_save.txt';        Antes = 2 },
    @{ Aba = 'Extras';    Sma = 'megamod_extras.sma'; Nomes = 'XName';    Pad = 'XDefault';    Save = 'megamod_extras_save.txt'; Antes = 1 },
    @{ Aba = 'Plus';      Sma = 'megamod_plus.sma';   Nomes = 'PName';    Pad = 'PDefault';    Save = 'megamod_plus_save.txt';   Antes = 0 },
    @{ Aba = 'Arena';     Sma = 'megamod_arena.sma';  Nomes = 'AName';    Pad = 'ADefault';    Save = 'megamod_arena_save.txt';  Antes = 0 },
    @{ Aba = 'Pro';       Sma = 'megamod_pro.sma';    Nomes = 'UName';    Pad = 'UDefault';    Save = 'megamod_pro_save.txt';    Antes = 0 }
)

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Editor MegaMod CS 1.6'; $form.Width = 720; $form.Height = 640; $form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Segoe UI', 10)
$tabs = New-Object System.Windows.Forms.TabControl; $tabs.Dock = 'Fill'

# aba Jogo: modo, dificuldade, bots
$modos = Ler-Nomes 'megamod.sma' 'ModeName'
$mainLine = if (Test-Path "$cfg\megamod_save.txt") { (Get-Content "$cfg\megamod_save.txt" -TotalCount 1) -split '\s+' } else { @('0', '1', '') }
$tJogo = New-Object System.Windows.Forms.TabPage 'Jogo'
$y = 20
function Rotulo($txt) { $l = New-Object System.Windows.Forms.Label; $l.Text = $txt; $l.Left = 20; $l.Top = $script:y; $l.Width = 200; $tJogo.Controls.Add($l) }
Rotulo 'Modo de jogo'
$cbModo = New-Object System.Windows.Forms.ComboBox; $cbModo.DropDownStyle = 'DropDownList'; $cbModo.Left = 230; $cbModo.Top = $y; $cbModo.Width = 420
$modos | ForEach-Object { [void]$cbModo.Items.Add($_) }
if ($cbModo.Items.Count) { $cbModo.SelectedIndex = [Math]::Min([int]$mainLine[0], $cbModo.Items.Count - 1) }
$tJogo.Controls.Add($cbModo); $y += 45
Rotulo 'Dificuldade dos bots'
$cbDif = New-Object System.Windows.Forms.ComboBox; $cbDif.DropDownStyle = 'DropDownList'; $cbDif.Left = 230; $cbDif.Top = $y; $cbDif.Width = 200
'Facil', 'Normal', 'Dificil', 'Expert' | ForEach-Object { [void]$cbDif.Items.Add($_) }
$cbDif.SelectedIndex = [Math]::Min([int]$mainLine[1], 3)
$tJogo.Controls.Add($cbDif); $y += 45
$aviso = New-Object System.Windows.Forms.Label; $aviso.Left = 20; $aviso.Top = $y; $aviso.Width = 640; $aviso.Height = 80
$aviso.Text = "Salve e abra o jogo normalmente. As outras abas ligam e desligam cada recurso.`nTudo tambem pode ser mudado dentro do jogo pelo /menu."
$tJogo.Controls.Add($aviso)
$tabs.TabPages.Add($tJogo)

$listas = @{}
foreach ($p in $plugins) {
    $nomes = Ler-Nomes $p.Sma $p.Nomes
    if (-not $nomes.Count) { continue }
    $pad = Padrao $p.Sma $p.Pad
    $bits = ''
    $linha = if (Test-Path "$cfg\$($p.Save)") { (Get-Content "$cfg\$($p.Save)" -TotalCount 1) -split '\s+' } else { @() }
    if ($linha.Count -gt $p.Antes) { $bits = $linha[$p.Antes] }
    $pg = New-Object System.Windows.Forms.TabPage $p.Aba
    $cl = New-Object System.Windows.Forms.CheckedListBox; $cl.Dock = 'Fill'; $cl.CheckOnClick = $true
    for ($i = 0; $i -lt $nomes.Count; $i++) {
        $on = if ($i -lt $bits.Length) { $bits[$i] -eq '1' } elseif ($i -lt $pad.Count) { $pad[$i] } else { $false }
        [void]$cl.Items.Add($nomes[$i], $on)
    }
    $bar = New-Object System.Windows.Forms.FlowLayoutPanel; $bar.Dock = 'Bottom'; $bar.Height = 40
    $b1 = New-Object System.Windows.Forms.Button; $b1.Text = 'Ligar todos'; $b1.Width = 130
    $b2 = New-Object System.Windows.Forms.Button; $b2.Text = 'Desligar todos'; $b2.Width = 130
    $b1.Add_Click({ $l = $this.Parent.Parent.Controls[0]; for ($i = 0; $i -lt $l.Items.Count; $i++) { $l.SetItemChecked($i, $true) } })
    $b2.Add_Click({ $l = $this.Parent.Parent.Controls[0]; for ($i = 0; $i -lt $l.Items.Count; $i++) { $l.SetItemChecked($i, $false) } })
    $bar.Controls.AddRange(@($b1, $b2))
    $pg.Controls.Add($cl); $pg.Controls.Add($bar)
    $tabs.TabPages.Add($pg)
    $listas[$p.Aba] = @{ Lista = $cl; Plugin = $p; Linha = $linha }
}

$salvar = New-Object System.Windows.Forms.Button; $salvar.Text = 'Salvar'; $salvar.Dock = 'Bottom'; $salvar.Height = 45
$salvar.Add_Click({
    foreach ($k in $listas.Keys) {
        $e = $listas[$k]; $p = $e.Plugin
        $bits = -join (0..($e.Lista.Items.Count - 1) | ForEach-Object { if ($e.Lista.GetItemChecked($_)) { '1' } else { '0' } })
        $campos = @()
        if ($p.Aba -eq 'Principal') { $campos = @($cbModo.SelectedIndex, $cbDif.SelectedIndex) }
        elseif ($p.Antes -gt 0) { $campos = @(0..($p.Antes - 1) | ForEach-Object { if ($_ -lt $e.Linha.Count -and $e.Linha[$_]) { $e.Linha[$_] } else { '0' } }) }
        (($campos + $bits) -join ' ') | Set-Content "$cfg\$($p.Save)" -Encoding ascii
    }
    Msg "Salvo! Abra o jogo (ou troque de mapa) para valer."
})

$form.Controls.Add($tabs); $form.Controls.Add($salvar)
[void]$form.ShowDialog()
