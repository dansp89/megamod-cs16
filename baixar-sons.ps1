# Baixa as vozes de anuncio (headshot, multi kill, first blood...) listadas em sons.txt
# e coloca em arquivos\sound\megamod. O que ja existe e mantido: para usar outra voz,
# basta trocar o .wav por outro com o mesmo nome.
$ProgressPreference = 'SilentlyContinue'
$aqui = Split-Path -Parent $MyInvocation.MyCommand.Path
$out  = Join-Path $aqui 'arquivos\sound\megamod'
# versao fixa do repositorio, para o conteudo nunca mudar sozinho
$base = 'https://raw.githubusercontent.com/ClaudiuHKS/AdvancedQuakeSounds/6e9d36a01469150c94bd68ccebe6d5ca6f0b9292/sound/AQS'
New-Item -ItemType Directory $out -Force | Out-Null
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$ok = 0; $falhas = @()
foreach ($l in Get-Content "$aqui\sons.txt" | Where-Object { $_ -and -not $_.StartsWith('#') }) {
    $nome, $orig = $l.Trim() -split '\s+'
    $dest = "$out\$nome.wav"; $tmp = "$dest.tmp"
    if (Test-Path $dest) { $ok++; continue }
    try {
        Invoke-WebRequest "$base/$orig.wav" -OutFile $tmp -UseBasicParsing -TimeoutSec 30
        # so aceita audio de verdade (cabecalho RIFF/WAVE)
        $b = [IO.File]::ReadAllBytes($tmp)
        if ($b.Length -lt 44 -or [Text.Encoding]::ASCII.GetString($b, 0, 4) -ne 'RIFF' -or [Text.Encoding]::ASCII.GetString($b, 8, 4) -ne 'WAVE') { throw 'nao e um .wav' }
        Move-Item $tmp $dest -Force; $ok++
    } catch { Remove-Item $tmp -Force -ErrorAction SilentlyContinue; $falhas += $nome }
}
Write-Host "Vozes de anuncio prontas: $ok"
if ($falhas) { Write-Host ("Nao foi possivel baixar: " + ($falhas -join ', ')) -ForegroundColor Yellow }
