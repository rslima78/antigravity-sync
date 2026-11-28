# Baixa do GitHub todos os projetos de repos.txt que ainda não existem nesta máquina.
#   .\clonar.ps1             só clona
#   .\clonar.ps1 -Instalar   clona e roda npm install / pip install em cada projeto
param([switch]$Instalar)
. (Join-Path $PSScriptRoot 'comum.ps1')
Testar-Git

function Instalar-Dependencias($pasta) {
    $manifestos = Get-ChildItem -LiteralPath $pasta -Recurse -Depth 2 -File -ErrorAction SilentlyContinue |
        Where-Object { ($_.Name -eq 'package.json' -or $_.Name -eq 'requirements.txt') -and ($_.FullName -notmatch '\\(node_modules|\.venv|venv)\\') }
    foreach ($m in $manifestos) {
        $dir = $m.DirectoryName
        if (-not $Instalar) { Write-Host "   falta instalar dependências em: $dir ($($m.Name))" -ForegroundColor DarkYellow; continue }
        Push-Location -LiteralPath $dir
        if ($m.Name -eq 'package.json') {
            Write-Host "   npm install em $dir" -ForegroundColor Cyan
            npm install --no-fund --no-audit
        } else {
            Write-Host "   pip install em $dir" -ForegroundColor Cyan
            if (-not (Test-Path '.venv')) { python -m venv .venv }
            & '.\.venv\Scripts\python.exe' -m pip install -q -r requirements.txt
        }
        Pop-Location
    }
}

foreach ($r in Ler-Repos) {
    $nome = $r.Rel
    if (Test-Path -LiteralPath (Join-Path $r.Caminho '.git')) {
        Write-Host "[já existe] $nome" -ForegroundColor DarkGray; continue
    }
    if (-not $r.Url) {
        Write-Host "[sem GitHub] $nome (publique no PC com novo-repo.ps1)" -ForegroundColor DarkYellow; continue
    }
    if ((Test-Path -LiteralPath $r.Caminho) -and (Get-ChildItem -LiteralPath $r.Caminho -Force | Select-Object -First 1)) {
        Write-Host "[pulei] ${nome}: a pasta já existe sem Git (cópia antiga do Drive?). Renomeie a pasta e rode de novo." -ForegroundColor Yellow
        continue
    }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $r.Caminho) | Out-Null
    Write-Host "[clonando] $nome" -ForegroundColor Cyan
    git clone -q $r.Url $r.Caminho
    if ($LASTEXITCODE -ne 0) { Write-Host "   erro ao clonar $($r.Url)" -ForegroundColor Red; continue }
    Instalar-Dependencias $r.Caminho
}

Write-Host ''
Write-Host 'Pronto. Lembre que .env e bancos .db não vêm do GitHub: copie-os do outro computador se precisar.' -ForegroundColor Green
