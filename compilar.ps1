# Compila todos os plugins megamod*.sma e copia os .amxx para:
#   - arquivos\addons\amxmodx\plugins (pacote)
#   - o jogo instalado (se o MegaMod ja foi instalado neste PC)
# Uso: dois cliques em compilar.bat. Com -SoSeMudou, compila so o que tiver codigo mais novo.
param([switch]$SoSeMudou, [switch]$SemJogo)

$ErrorActionPreference = 'Stop'
$aqui = Split-Path -Parent $MyInvocation.MyCommand.Path
$scr  = Join-Path $aqui 'arquivos\addons\amxmodx\scripting'
$plg  = Join-Path $aqui 'arquivos\addons\amxmodx\plugins'
$comp = Join-Path $scr 'amxxpc.exe'

# em uma copia git do projeto, liga o hook que recompila sozinho a cada commit
if ((Test-Path (Join-Path $aqui '.git')) -and (Get-Command git -ErrorAction SilentlyContinue)) {
    git -C $aqui config core.hooksPath .githooks 2>$null
}

if (-not (Test-Path $comp)) { Write-Host "Compilador nao encontrado: $comp" -ForegroundColor Red; exit 1 }

# pasta do jogo (gravada pelo instalador)
$jogoPlg = $null
$mem = Join-Path $env:APPDATA 'MegaModCS16\pasta.txt'
if (-not $SemJogo -and (Test-Path $mem)) {
    $cs = (Get-Content $mem -Raw).Trim()
    if (Test-Path "$cs\addons\amxmodx\plugins") { $jogoPlg = "$cs\addons\amxmodx\plugins" }
}

$erros = 0; $feitos = 0
Push-Location $scr
try {
    foreach ($sma in Get-ChildItem $scr -Filter 'megamod*.sma') {
        $nome = $sma.BaseName
        $amxx = Join-Path $plg "$nome.amxx"
        if ($SoSeMudou -and (Test-Path $amxx) -and (Get-Item $amxx).LastWriteTime -ge $sma.LastWriteTime) { continue }

        Write-Host "Compilando $($sma.Name)..."
        $saida = & $comp $sma.Name "-o$nome.amxx" 2>&1
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path "$nome.amxx")) {
            Write-Host ($saida | Out-String) -ForegroundColor Red
            Write-Host "ERRO ao compilar $($sma.Name)" -ForegroundColor Red
            $erros++; continue
        }
        Move-Item "$nome.amxx" $amxx -Force
        if ($jogoPlg) {
            Copy-Item $amxx $jogoPlg -Force
            Copy-Item $sma.FullName (Join-Path (Split-Path $jogoPlg) 'scripting') -Force
        }
        $feitos++
    }
}
finally { Pop-Location }

if ($feitos) { Write-Host "$feitos plugin(s) compilado(s)$(if ($jogoPlg) { ' e copiado(s) para o jogo' })." -ForegroundColor Green }
elseif (-not $erros) { Write-Host "Nada para compilar (tudo atualizado)." }
exit $erros
