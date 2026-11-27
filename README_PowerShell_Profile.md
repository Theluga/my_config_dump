![Exemplo do terminal personalizado](terminal.png)

# Perfil do PowerShell

Um perfil do PowerShell com prompt integrado ao Git, atalhos para comandos GNU,
personalizações do PSReadLine e pesquisa por trechos no histórico.

## Instalação

São necessários o PowerShell 5.1 ou posterior, PSReadLine, Git, um terminal
compatível com ANSI e uma Nerd Font para o ícone padrão do Git. Os utilitários
GNU devem estar no `PATH` para que seus atalhos funcionem.

Se necessário, crie seu perfil:

```powershell
New-Item -ItemType Directory -Path (Split-Path -Parent $PROFILE) -Force | Out-Null
if (-not (Test-Path -LiteralPath $PROFILE)) {
    New-Item -ItemType File -Path $PROFILE -Force | Out-Null
}
notepad $PROFILE
```

Adicione ao perfil uma linha que carregue o perfil deste repositório no escopo
atual (*dot-sourcing*), substituindo o caminho pela localização no seu
computador:

```powershell
. 'C:\path\to\Powershell_Profile\Microsoft.PowerShell_profile.ps1'
```

Reinicie o PowerShell ou execute `. $PROFILE` para carregá-lo.

## Configuração

Edite a seção `Configuration` no início de
[`Microsoft.PowerShell_profile.ps1`](Microsoft.PowerShell_profile.ps1) e
reinicie o PowerShell. A reinicialização também remove associações de teclas e
aliases antigos quando você os remove ou altera.

| Configuração | Padrão | Finalidade |
|---|---|---|
| `Lang` | `C.UTF-8` | Define a variável de ambiente `LANG`. |
| `NativeArgumentPassing` | `Standard` | Define a variável de ambiente `PSNativeCommandArgumentPassing`. Ela é separada da variável de preferência `$PSNativeCommandArgumentPassing` do PowerShell. |
| `PathSeparator` | `/` | Use `/` ou `\` nos caminhos exibidos, na saída de `which`, nos caminhos dos executáveis e nos atalhos de normalização de caminhos. |
| `GnuUtilities` | `cat`, `grep`, `ls`, `man`, `find`, `cp`, `rm`, `mv` | Nomes dos executáveis a procurar no `PATH`. |
| `NativeUtilityColor` | `auto` | Modo de cor padrão para `ls` e `grep`: `auto`, `always` ou `never`. |
| `GitColor` | `auto` | Valor de `color.ui` do Git apenas para a sessão, como `auto`, `always` ou `never`. |
| `GitLogCount` | `20` | Número de commits exibidos por `gl` por padrão. |
| `PromptColors` | Índices de 256 cores ANSI | Cores usadas pelo prompt; consulte as funções padrão abaixo. |
| `PromptIcons` | Símbolos de Git, prompt, para cima e para baixo | Símbolos do prompt, expressos como caracteres Unicode ou strings. |
| `EditMode` | `Emacs` | Modo de edição do PSReadLine. |
| `HistorySaveStyle` | `SaveIncrementally` | Modo de gravação do histórico do PSReadLine. |
| `MaximumHistoryCount` | `50000` | Número máximo de entradas no histórico do PSReadLine. |
| `IgnoreHistoryLeadingSpace` | `$true` | Não salva comandos que começam com um espaço. |
| `PredictionSource` | `History` | Fonte das sugestões do PSReadLine. |
| `PredictionViewStyle` | `InlineView` | Forma de exibição das sugestões do PSReadLine. |
| `CompletionQueryItems` | `100` | Quantidade de candidatos a partir da qual a conclusão pede confirmação antes de exibir os resultados. Use `[int]::MaxValue` para praticamente desativar a confirmação. |
| `SyntaxColors` | Cores hexadecimais inspiradas no Nord | Cores de realce de sintaxe do PSReadLine. |
| `Keys` | Consulte os atalhos de teclado abaixo | Tecla ou combinação de teclas do PSReadLine atribuída a cada ação. |

Use valores compatíveis com a versão instalada do PSReadLine para suas
configurações e combinações de teclas. As configurações de sugestões podem não
estar disponíveis em versões antigas ou hosts sem suporte.

## Prompt

O prompt mostra o caminho atual, seguido das informações do Git quando estiver
dentro de um repositório, e o símbolo do prompt na linha seguinte. O status do
Git é atualizado a cada exibição do prompt; isso pode levar mais tempo em
repositórios grandes.

As cores padrão do prompt são índices da paleta ANSI de 256 cores:

| Chave de `PromptColors` | Padrão | Uso |
|---|---:|---|
| `Blue` | 39 | Caminho atual |
| `Green` | 114 | Branch sem alterações e alterações preparadas |
| `Yellow` | 220 | Branch com alterações, modificações não preparadas e arquivos não rastreados |
| `Red` | 203 | Exclusões não preparadas e conflitos |
| `Cyan` | 81 | Quantidade de commits à frente |
| `Orange` | 208 | Quantidade de commits atrás |
| `Pink` | 212 | Símbolo do prompt |

A branch fica amarela se houver alterações em arquivos rastreados ou arquivos
não rastreados; caso contrário, fica verde. Em estado de HEAD destacado, é
exibido o hash curto do commit. Os contadores identificam exclusões preparadas
e não preparadas (`-`), modificações (`~`), adições preparadas (`+`), arquivos
não rastreados (`?`), renomeações ou cópias preparadas (`>`) e conflitos (`!`).
As quantidades de commits à frente e atrás usam os símbolos configuráveis para
cima e para baixo.

## Comandos e cores

O perfil procura cada nome de `GnuUtilities` no `PATH`. Se encontrar um
executável, substitui um alias ou função existente com esse nome. `ls` e `grep`
são funções que acrescentam o modo de cor configurado; os demais nomes se tornam
aliases. Quando um executável não é encontrado, o comando existente permanece
inalterado. Verifique se os primeiros executáveis `ls` e `grep` encontrados
oferecem suporte à opção GNU `--color`.

No modo padrão `auto`, as cores são usadas quando o utilitário detecta um
terminal, mas não na saída redirecionada. É possível substituir o padrão em cada
comando:

```powershell
grep --color=always pattern file.txt
grep --color=never pattern file.txt
ls --color=never
```

O `color.ui` do Git é definido para o processo atual por meio de
`GIT_CONFIG_COUNT`, sem modificar arquivos de configuração do Git nem substituir
entradas existentes do ambiente. Configurações de cor específicas de comandos
do Git e `git -c color.ui=...` podem substituí-lo. Um valor existente inválido
de `GIT_CONFIG_COUNT` gera um erro.

`which name` lista os comandos do PowerShell correspondentes e seus caminhos ou
definições.

Os atalhos do Git a seguir encaminham argumentos adicionais ao Git:

| Atalho | Comando |
|---|---|
| `g` | `git` |
| `gs` / `gst` | `git status --short --branch` / `git status` |
| `gd` / `gds` | `git diff` / `git diff --staged` |
| `gl` | `git log --oneline --decorate -20` por padrão |
| `gpl` / `gps` | `git pull` / `git push` |
| `gco` / `gcp` / `gsw` | `git checkout` / `git cherry-pick` / `git switch` |
| `gb` / `ga` | `git branch` / `git add` |
| `gc` / `gcm` | `git commit` / `git commit -m` |

## Histórico e conclusão

Por padrão, o PSReadLine salva o histórico incrementalmente. Com
`IgnoreHistoryLeadingSpace` habilitado, comandos que começam com um espaço não
são salvos.

As setas para cima e para baixo pesquisam o arquivo de histórico salvo, dos
comandos mais recentes para os mais antigos. Com a entrada vazia, percorrem todas
as entradas; caso contrário, procuram o texto atual em qualquer parte do comando,
sem diferenciar maiúsculas de minúsculas. Ao passar do resultado mais antigo, a
seta para cima volta ao mais recente; ao passar do mais recente, a seta para
baixo restaura a entrada original. O arquivo de histórico é lido quando uma
nova pesquisa começa, e os resultados são mantidos em memória durante a
navegação.

Tab abre a conclusão em menu e converte as barras invertidas para
`PathSeparator`.

## Atalhos de teclado

| Configuração em `Keys` | Padrão | Ação |
|---|---|---|
| `HistoryBackward` | `UpArrow` | Pesquisar comandos correspondentes mais antigos |
| `HistoryForward` | `DownArrow` | Pesquisar comandos correspondentes mais recentes |
| `Completion` | `Tab` | Conclusão em menu e normalização de caminhos |
| `NormalizePath` | `Ctrl+\` | Normalizar barras invertidas na linha atual |
| `BackwardWord` | `Ctrl+LeftArrow` | Voltar uma palavra |
| `ForwardWord` | `Ctrl+RightArrow` | Avançar uma palavra |
| `BackwardKillWord` | `Ctrl+Backspace` | Excluir a palavra anterior |
| `KillWord` | `Ctrl+Delete` | Excluir a próxima palavra |

## Desempenho e verificação

Na inicialização, as configurações do PSReadLine são agrupadas e a busca por
executáveis termina na primeira correspondência. A leitura do histórico é
agrupada e a filtragem evita um pipeline do PowerShell para cada linha. O status
do Git no prompt continua sendo atualizado, sem uso de cache.

Verifique os comandos e o caminho do histórico:

```powershell
Get-Command git, ls, grep, cat
Get-Module PSReadLine -ListAvailable
(Get-PSReadLineOption).HistorySavePath
```
