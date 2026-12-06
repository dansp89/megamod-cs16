# Baixa os mapas extras listados em mapas.txt do GameBanana e coloca em arquivos\
# (maps, texturas .wad, sons, modelos). Nunca inclui executaveis nem WADs nativos do jogo.
# Mapas que ja existem em arquivos\maps sao pulados.
param([switch]$Silencioso)

$ProgressPreference = 'SilentlyContinue'
$aqui = Split-Path -Parent $MyInvocation.MyCommand.Path
$out  = Join-Path $aqui 'arquivos'
$tmp  = Join-Path $env:TEMP 'megamod-mapas'
New-Item -ItemType Directory "$out\maps", $tmp -Force | Out-Null

$nativos = 'cached.wad','fonts.wad','gfx.wad','decals.wad','halflife.wad','liquids.wad','spraypaint.wad','xeno.wad','cstrike.wad','tempdecal.wad','pldecal.wad'
$res = 'maps','sound','models','gfx','sprites','overviews'
$lista = Get-Content "$aqui\mapas.txt" | Where-Object { $_ -and -not $_.StartsWith('#') }
$ok = 0; $falhas = @()
$i = 0
foreach ($l in $lista) {
    $i++
    $nome, $id = $l.Trim() -split '\s+'
    Write-Progress -Activity 'Baixando mapas' -Status "$nome ($i de $($lista.Count))" -PercentComplete ($i * 100 / $lista.Count)
    if (Get-ChildItem "$out\maps" -Filter "$nome*.bsp" -ErrorAction SilentlyContinue) { $ok++; continue }
    try {
        $f = "$tmp\$nome.bin"; $x = "$tmp\$nome"
        Invoke-WebRequest "https://gamebanana.com/dl/$id" -OutFile $f -Headers @{ 'User-Agent' = 'Mozilla/5.0' } -UseBasicParsing
        Remove-Item $x -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory $x | Out-Null
        tar -xf $f -C $x 2>$null
        $bsp = Get-ChildItem $x -Recurse -Filter *.bsp
        $exe = Get-ChildItem $x -Recurse -Include *.exe,*.dll,*.bat,*.cmd,*.vbs,*.js,*.ps1,*.scr,*.com
        if (-not $bsp -or $exe) { $falhas += $nome; continue }
        $mapsDir = Get-ChildItem $x -Recurse -Directory | Where-Object { $_.Name -ieq 'maps' } | Select-Object -First 1
        if ($mapsDir) {
            $base = $mapsDir.Parent.FullName
            foreach ($r in $res) {
                $s = Get-ChildItem $base -Directory | Where-Object { $_.Name -ieq $r }
                if ($s) { robocopy $s.FullName "$out\$($r.ToLower())" /E /XC /XN /XO /NFL /NDL /NJH /NJS | Out-Null }
            }
        } else { $bsp | Copy-Item -Destination "$out\maps" }
        Get-ChildItem $x -Recurse -Filter *.wad | Where-Object { $nativos -notcontains $_.Name.ToLower() -and -not (Test-Path "$out\$($_.Name)") } | Copy-Item -Destination $out
        $ok++
    } catch { $falhas += $nome }
}
Write-Progress -Activity 'Baixando mapas' -Completed
Get-ChildItem "$out\maps" -File | Where-Object { $_.Name -cne $_.Name.ToLower() } | ForEach-Object { $t = "$($_.FullName).tmp"; Rename-Item $_.FullName $t; Rename-Item $t $_.Name.ToLower() }
foreach ($w in $nativos) { Remove-Item "$out\$w" -Force -ErrorAction SilentlyContinue }
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "Mapas prontos: $ok de $($lista.Count)"
if ($falhas) { Write-Host ("Nao foi possivel baixar: " + ($falhas -join ', ')) -ForegroundColor Yellow }
