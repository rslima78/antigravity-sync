# Sincronização dos projetos com Git

Esta pasta fica em `D:\Antigravity\_git` nos dois computadores.

| Arquivo | Para que serve |
|---|---|
| `Sincronizar.bat` | Salva tudo que mudou, recebe o que veio da outra máquina e envia. Rode **ao terminar** e **ao começar** a trabalhar. |
| `Status.bat` | Só mostra a situação de cada projeto, sem mudar nada. |
| `Clonar.bat` | No computador novo: baixa todos os projetos e instala as dependências. |
| `novo-repo.ps1` | Publica uma pasta nova no GitHub (privado) e a inclui em `repos.txt`. |
| `repos.txt` | Lista dos projetos sincronizados. |
| `gitignore-padrao.txt` | `.gitignore` usado nos projetos novos. |

## Rotina
1. Chegou no computador: `Sincronizar.bat`.
2. Trabalhe à vontade; nada fica sincronizando em segundo plano.
3. Vai sair: `Sincronizar.bat`.

## O que NÃO vai para o GitHub
`node_modules`, `.venv`, builds, `.env` e bancos `.db`/`.sqlite`.
O script para e avisa se algum desses escapar do `.gitignore`.
Para levar um `.env` ou um banco para a outra máquina, copie-o à mão (pendrive ou uma pasta do Drive **fora** de `D:\Antigravity`).

## Se aparecer CONFLITO
Você mexeu no mesmo arquivo nas duas máquinas sem sincronizar. Suas alterações estão salvas.
Abra o projeto no Antigravity/VS Code, rode `git pull --rebase` e use o painel de controle de versão para escolher o que fica.
