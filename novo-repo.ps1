# Coloca uma pasta no Git, cria o repositório PRIVADO no GitHub e adiciona em repos.txt.
#   .\novo-repo.ps1 "Maria Anita\projetoBOLETIM"
#   .\novo-repo.ps1 "Maria Anita\fotosapp" -Nome fotos-ma
#   .\novo-repo.ps1 "Maria Anita\projetoBOLETIM" -Url https://github.com/rslima78/projetoBOLETIM.git
# Com -Url, use um repositório vazio que você criou em github.com/new (não precisa do GitHub CLI).
# Sem -Url, o script cria o repositório com o GitHub CLI (winget install GitHub.cli; gh auth login).
param(
    [Parameter(Mandatory = $true)][string]$Pasta,
    [string]$Nome,
    [string]$Url,
    [switch]$Publico
)
$UrlInformada = $Url   # guardar: no PowerShell $url e $Url são a mesma variável
. (Join-Path $PSScriptRoot 'comum.ps1')
Testar-Git

if ([IO.Path]::IsPathRooted($Pasta)) { $caminho = $Pasta } else { $caminho = Join-Path $Raiz $Pasta }
if (-not (Test-Path -LiteralPath $caminho)) { Write-Host "Pasta não encontrada: $caminho" -ForegroundColor Red; exit 1 }
$caminho = (Resolve-Path -LiteralPath $caminho).Path.TrimEnd('\')
$rel = $caminho.Substring($Raiz.Length).TrimStart('\')
if (-not $Nome) { $Nome = ((Split-Path -Leaf $caminho) -replace '[^A-Za-z0-9._-]+', '-').Trim('-') }

Push-Location -LiteralPath $caminho
try {
    if (-not (Test-Path '.gitignore')) {
        Copy-Item (Join-Path $PSScriptRoot 'gitignore-padrao.txt') '.gitignore'
        Write-Host 'Criei um .gitignore padrão.' -ForegroundColor Cyan
    }
    if (-not (Test-Path '.git')) { git init -q -b main }

    git add -A 2>$null
    $prob = Checar-Preparados
    if ($prob.Count -gt 0) {
        git reset -q
        Write-Host 'Parei. Estes arquivos não devem ir para o GitHub; acrescente-os ao .gitignore:' -ForegroundColor Red
        $prob | ForEach-Object { Write-Host "  $_" }
        exit 1
    }

    $lista = @(git -c core.quotepath=false diff --cached --name-only)
    if ($lista.Count -gt 0) {
        Write-Host "$($lista.Count) arquivo(s) serão enviados. Pastas principais:" -ForegroundColor Cyan
        $lista | ForEach-Object { ($_ -split '/')[0] } | Group-Object | Sort-Object Count -Descending |
            Select-Object -First 15 | ForEach-Object { Write-Host ('  {0,5}  {1}' -f $_.Count, $_.Name) }
        Write-Host 'Confira se não há planilhas com dados de alunos, senhas ou arquivos grandes.' -ForegroundColor Yellow
        $ok = Read-Host 'Continuar? (s/n)'
        if ($ok -notmatch '^[sS]') { git reset -q; Write-Host 'Cancelado, nada foi enviado.'; exit 0 }
        git commit -q -m 'Primeiro commit' | Out-Null
    }

    $url = git remote get-url origin 2>$null
    if ((-not $url) -and $UrlInformada) {
        git remote add origin $UrlInformada
        $url = $UrlInformada
    }
    if ($url) {
        git push -u origin (git branch --show-current)
        if ($LASTEXITCODE -ne 0) { Write-Host 'Erro ao enviar. O repositório existe e está vazio?' -ForegroundColor Red; exit 1 }
    } else {
        if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
            Write-Host 'Falta o GitHub CLI. Rode:  winget install GitHub.cli   e depois   gh auth login' -ForegroundColor Red
            exit 1
        }
        $vis = '--private'; if ($Publico) { $vis = '--public' }
        gh repo create $Nome $vis --source . --remote origin --push
        if ($LASTEXITCODE -ne 0) { Write-Host 'Erro ao criar no GitHub (o nome já existe? use -Nome outro-nome).' -ForegroundColor Red; exit 1 }
        $url = git remote get-url origin
    }
}
finally { Pop-Location }

# Atualiza repos.txt
$linhas = @(Get-Content -LiteralPath $ListaRepos -Encoding UTF8)
$padrao = '^\s*' + [regex]::Escape($rel) + '\s*;'
$achou = $false
for ($i = 0; $i -lt $linhas.Count; $i++) {
    if ($linhas[$i] -match $padrao) { $linhas[$i] = "$rel;$url"; $achou = $true }
}
if (-not $achou) { $linhas += "$rel;$url" }
Set-Content -LiteralPath $ListaRepos -Value $linhas -Encoding UTF8

Write-Host "Pronto: $rel -> $url" -ForegroundColor Green
Write-Host 'Rode Sincronizar.bat para enviar também a repos.txt atualizada.'
