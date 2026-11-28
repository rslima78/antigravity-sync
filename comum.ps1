# Funções usadas por sync.ps1, clonar.ps1 e novo-repo.ps1
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$Raiz = Split-Path -Parent $PSScriptRoot          # D:\Antigravity
$ListaRepos = Join-Path $PSScriptRoot 'repos.txt'

function Testar-Git {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Host 'Git não encontrado. Instale com:  winget install Git.Git' -ForegroundColor Red
        exit 1
    }
}

function Ler-Repos {
    Get-Content -LiteralPath $ListaRepos -Encoding UTF8 |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ -and -not $_.StartsWith('#') } |
        ForEach-Object {
            $p = $_.Split(';', 2)
            $rel = $p[0].Trim()
            $url = ''
            if ($p.Count -gt 1) { $url = $p[1].Trim() }
            [pscustomobject]@{ Rel = $rel; Url = $url; Caminho = (Join-Path $Raiz $rel) }
        }
}

# Arquivos que nunca devem ir para o GitHub
$PadraoPerigoso = '(^|/)\.env($|\.)|\.db$|\.sqlite3?$|\.db-(wal|shm|journal)$|(^|/)node_modules/|(^|/)\.venv/|(^|/)venv/'

function Checar-Preparados {
    # Confere o que foi preparado com "git add" antes do commit.
    $problemas = @()
    $arquivos = git -c core.quotepath=false diff --cached --name-only --diff-filter=AM
    foreach ($a in $arquivos) {
        if (($a -match $PadraoPerigoso) -and ($a -notmatch '\.example$')) {
            $problemas += "$a (arquivo sensível ou de dependência)"
            continue
        }
        $f = Join-Path (Get-Location) $a
        if ((Test-Path -LiteralPath $f) -and ((Get-Item -LiteralPath $f).Length -gt 50MB)) {
            $problemas += "$a (maior que 50 MB)"
        }
    }
    return ,$problemas
}
