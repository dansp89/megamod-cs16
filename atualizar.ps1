# Atualizador: baixa a versao mais nova do MegaMod do GitHub e reinstala.
# Mantem mapas ja baixados e todas as suas configuracoes, ranking e progresso.
$ErrorActionPreference = 'Stop'
$aqui = Split-Path -Parent $MyInvocation.MyCommand.Path
$url = 'https://codeload.github.com/dansp89/megamod-cs16/zip/refs/heads/main'
$tmp = Join-Path $env:TEMP ('megamod_upd_' + [guid]::NewGuid().ToString('N'))
try {
    New-Item -ItemType Directory $tmp | Out-Null
    Write-Host "Baixando a versao mais nova..." -ForegroundColor Cyan
    Invoke-WebRequest $url -OutFile "$tmp\mm.zip" -UseBasicParsing
    Expand-Archive "$tmp\mm.zip" "$tmp\x"
    $src = Get-ChildItem "$tmp\x" -Directory | Select-Object -First 1
    # copia tudo por cima, exceto a pasta .git (mapas nao vem no zip, entao os seus ficam)
    robocopy $src.FullName $aqui /E /XD .git /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "falha ao copiar os arquivos (robocopy $LASTEXITCODE)" }
    Write-Host "Atualizado. Instalando no jogo..." -ForegroundColor Green
    & (Join-Path $aqui 'instalar.ps1')
}
catch {
    Add-Type -AssemblyName System.Windows.Forms
    [void][System.Windows.Forms.MessageBox]::Show("Nao deu para atualizar: $($_.Exception.Message)`nVerifique a internet e tente de novo.", 'MegaMod CS 1.6', 'OK', 'Warning')
    exit 1
}
finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
