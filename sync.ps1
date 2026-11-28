# Sincroniza todos os projetos de repos.txt com o GitHub.
#   .\sync.ps1            salva alterações locais, recebe e envia
#   .\sync.ps1 -Status    só mostra a situação, sem mudar nada
#   .\sync.ps1 -Mensagem "ajuste no conselho de classe"
param(
    [switch]$Status,
    [string]$Mensagem
)
. (Join-Path $PSScriptRoot 'comum.ps1')
Testar-Git

if (-not $Mensagem) { $Mensagem = "sync $env:COMPUTERNAME $(Get-Date -Format 'yyyy-MM-dd HH:mm')" }
$resumo = New-Object System.Collections.ArrayList
function Anotar($proj, $txt, $cor) { [void]$resumo.Add([pscustomobject]@{ Projeto = $proj; Resultado = $txt; Cor = $cor }) }

foreach ($r in Ler-Repos) {
    $nome = $r.Rel
    Write-Host "-> $nome" -ForegroundColor DarkGray

    if (-not (Test-Path -LiteralPath (Join-Path $r.Caminho '.git'))) {
        Anotar $nome 'não existe nesta máquina (rode Clonar.bat)' 'DarkGray'; continue
    }

    Push-Location -LiteralPath $r.Caminho
    try {
        if ((Test-Path '.git\rebase-merge') -or (Test-Path '.git\rebase-apply') -or (Test-Path '.git\MERGE_HEAD')) {
            Anotar $nome 'conflito pendente de antes: abra o projeto e resolva' 'Red'; continue
        }
        $gd = git rev-parse --git-dir 2>&1
        if ($LASTEXITCODE -ne 0) {
            if ("$gd" -match 'dubious ownership') {
                Anotar $nome ('pasta com outro dono. Rode:  git config --global --add safe.directory "' + ($r.Caminho -replace '\\', '/') + '"') 'Red'
            } else { Anotar $nome ('erro do Git: ' + (($gd | Select-Object -First 1) -as [string])) 'Red' }
            continue
        }
        $branch = git branch --show-current
        if (-not $branch) { Anotar $nome 'fora de uma branch (detached HEAD), pulei' 'Red'; continue }
        $temRemoto = [bool](git remote)
        $alteracoes = @(git status --porcelain).Count

        # ---------- modo só consulta ----------
        if ($Status) {
            $txt = "$alteracoes alteração(ões) local(is)"
            $cor = 'Green'
            if ($alteracoes -gt 0) { $cor = 'Yellow' }
            if ($temRemoto) {
                git fetch -q 2>$null
                $ab = git rev-list --left-right --count 'HEAD...@{u}' 2>$null
                if ($ab) {
                    $enviar, $receber = ($ab -split '\s+')
                    $txt += ", $enviar para enviar, $receber para receber"
                    if ([int]$enviar -gt 0 -or [int]$receber -gt 0) { $cor = 'Yellow' }
                } else { $txt += ', branch ainda não enviada'; $cor = 'Yellow' }
            } else { $txt += ', sem GitHub'; $cor = 'DarkYellow' }
            Anotar $nome $txt $cor; continue
        }

        # ---------- 1. salvar o que mudou ----------
        $fezCommit = $false
        if ($alteracoes -gt 0) {
            git add -A 2>$null
            $prob = Checar-Preparados
            if ($prob.Count -gt 0) {
                git reset -q
                Anotar $nome ('PARADO, ajuste o .gitignore: ' + ($prob -join '; ')) 'Red'; continue
            }
            git commit -q -m $Mensagem | Out-Null
            if ($LASTEXITCODE -ne 0) { Anotar $nome 'erro ao fazer o commit' 'Red'; continue }
            $fezCommit = $true
        }

        if (-not $temRemoto) {
            if ($fezCommit) { Anotar $nome 'salvo só nesta máquina (sem GitHub)' 'DarkYellow' }
            else { Anotar $nome 'nada mudou (sem GitHub)' 'DarkYellow' }
            continue
        }

        # ---------- 2. receber da outra máquina ----------
        $antes = git rev-parse HEAD
        $upstream = git rev-parse --abbrev-ref '@{u}' 2>$null
        if ($upstream) {
            $saida = git pull --rebase -q 2>&1
            if ($LASTEXITCODE -ne 0) {
                git rebase --abort 2>$null
                Anotar $nome 'CONFLITO ao receber. Suas alterações estão salvas; abra o projeto e rode "git pull --rebase" para resolver' 'Red'
                continue
            }
        }
        $recebeu = ($antes -ne (git rev-parse HEAD))

        # ---------- 3. enviar ----------
        $paraEnviar = 1
        if ($upstream) { $paraEnviar = [int](git rev-list --count '@{u}..HEAD') }
        if ($paraEnviar -gt 0) {
            if ($upstream) { $saida = git push -q 2>&1 } else { $saida = git push -q -u origin $branch 2>&1 }
            if ($LASTEXITCODE -ne 0) {
                Anotar $nome ('ERRO ao enviar: ' + (($saida | Select-Object -Last 1) -as [string])) 'Red'; continue
            }
        }

        $partes = @()
        if ($fezCommit -or $paraEnviar -gt 0) { $partes += 'enviado' }
        if ($recebeu) { $partes += 'recebeu atualizações' }
        if ($partes.Count -eq 0) { Anotar $nome 'em dia' 'Green' }
        else { Anotar $nome ('OK: ' + ($partes -join ' e ')) 'Green' }
    }
    finally { Pop-Location }
}

Write-Host ''
Write-Host '================ RESUMO ================'
foreach ($l in $resumo) { Write-Host ('{0,-38} {1}' -f $l.Projeto, $l.Resultado) -ForegroundColor $l.Cor }
