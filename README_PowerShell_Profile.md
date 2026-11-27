First in English, Depois em português.
![Exemplo do terminal personalizado](terminal.png)

# PowerShell Profile

A PowerShell profile with a Git-aware prompt, GNU command shortcuts, PSReadLine
customizations, and substring history search.

## Installation

Requires PowerShell 5.1 or later, PSReadLine, Git, an ANSI-compatible terminal,
and a Nerd Font for the default Git icon. GNU utilities must be on `PATH` to use
their shortcuts.

Create your profile if necessary:

```powershell
New-Item -ItemType Directory -Path (Split-Path -Parent $PROFILE) -Force | Out-Null
if (-not (Test-Path -LiteralPath $PROFILE)) {
    New-Item -ItemType File -Path $PROFILE -Force | Out-Null
}
notepad $PROFILE
```

Add a line to the profile that dot-sources this repository's profile, replacing
the path with its location on your computer:

```powershell
. 'C:\path\to\Powershell_Profile\Microsoft.PowerShell_profile.ps1'
```

Restart PowerShell or run `. $PROFILE` to load it.

## Configuration

Edit the `Configuration` section at the top of
[`Microsoft.PowerShell_profile.ps1`](Microsoft.PowerShell_profile.ps1), then
restart PowerShell. Restarting also clears old key bindings and aliases when
you remove or change them.

| Setting | Default | Purpose |
|---|---|---|
| `Lang` | `C.UTF-8` | Sets the `LANG` environment variable. |
| `NativeArgumentPassing` | `Standard` | Sets the `PSNativeCommandArgumentPassing` environment variable. This is separate from PowerShell's `$PSNativeCommandArgumentPassing` preference variable. |
| `PathSeparator` | `/` | Use `/` or `\` for displayed paths, `which` output, executable paths, and path-normalization shortcuts. |
| `GnuUtilities` | `cat`, `grep`, `ls`, `man`, `find`, `cp`, `rm`, `mv` | Executable names to discover on `PATH`. |
| `NativeUtilityColor` | `auto` | Default `ls` and `grep` color mode: `auto`, `always`, or `never`. |
| `GitColor` | `auto` | Session-only Git `color.ui` value, such as `auto`, `always`, or `never`. |
| `GitLogCount` | `20` | Number of commits shown by `gl` by default. |
| `PromptColors` | ANSI 256-color indices | Colors used by the prompt; see the default roles below. |
| `PromptIcons` | Git, prompt, up and down symbols | Prompt symbols, expressed as Unicode characters or strings. |
| `EditMode` | `Emacs` | PSReadLine editing mode. |
| `HistorySaveStyle` | `SaveIncrementally` | PSReadLine history persistence mode. |
| `MaximumHistoryCount` | `50000` | Maximum PSReadLine history entries. |
| `IgnoreHistoryLeadingSpace` | `$true` | Skip saving commands that start with a space. |
| `PredictionSource` | `History` | PSReadLine prediction source. |
| `PredictionViewStyle` | `InlineView` | PSReadLine prediction display. |
| `CompletionQueryItems` | `100` | Candidate count at which completion prompts before displaying results. Use `[int]::MaxValue` to effectively disable the prompt. |
| `SyntaxColors` | Nord-inspired hex colors | PSReadLine syntax-highlighting colors. |
| `Keys` | See keyboard shortcuts below | PSReadLine key or chord assigned to each action. |

Use values supported by your installed PSReadLine version for its settings and
key chords. Prediction settings may be unavailable in older versions or
unsupported hosts.

## Prompt

The prompt shows the current path, followed by Git information when inside a
repository, then a prompt symbol on the next line. Git status is refreshed on
every prompt; this may take longer in large repositories.

Default prompt colors are ANSI 256-color indices:

| `PromptColors` key | Default | Usage |
|---|---:|---|
| `Blue` | 39 | Current path |
| `Green` | 114 | Clean branch and staged changes |
| `Yellow` | 220 | Changed branch, unstaged modifications, and untracked files |
| `Red` | 203 | Unstaged deletions and conflicts |
| `Cyan` | 81 | Ahead count |
| `Orange` | 208 | Behind count |
| `Pink` | 212 | Prompt symbol |

The branch is yellow if tracked or untracked changes exist, otherwise green.
Detached HEAD displays the short commit hash. Counts identify staged and
unstaged deletions (`-`), modifications (`~`), staged additions (`+`),
untracked files (`?`), staged renames or copies (`>`), and conflicts (`!`).
Ahead and behind counts use the configurable up and down symbols.

## Commands and colors

The profile looks up each name in `GnuUtilities` on `PATH`. If an executable is
found, it replaces an existing alias or function with that name. `ls` and
`grep` are wrappers that add the configured color mode; the other names become
aliases. Missing executables leave existing commands unchanged. Ensure the
first matching `ls` and `grep` support GNU `--color`.

With the default `auto` mode, color is used when the utility detects a terminal,
but not for redirected output. Override the default per command:

```powershell
grep --color=always pattern file.txt
grep --color=never pattern file.txt
ls --color=never
```

Git's `color.ui` is set for the current process through `GIT_CONFIG_COUNT`,
without modifying Git configuration files or replacing existing environment
entries. Git's command-specific color settings and `git -c color.ui=...` can
override it. An invalid existing `GIT_CONFIG_COUNT` produces an error.

`which name` lists matching PowerShell commands and their paths or definitions.

The following Git shortcuts pass additional arguments through to Git:

| Shortcut | Command |
|---|---|
| `g` | `git` |
| `gs` / `gst` | `git status --short --branch` / `git status` |
| `gd` / `gds` | `git diff` / `git diff --staged` |
| `gl` | `git log --oneline --decorate -20` by default |
| `gpl` / `gps` | `git pull` / `git push` |
| `gco` / `gcp` / `gsw` | `git checkout` / `git cherry-pick` / `git switch` |
| `gb` / `ga` | `git branch` / `git add` |
| `gc` / `gcm` | `git commit` / `git commit -m` |

## History and completion

PSReadLine saves history incrementally by default. A command starting with a
space is not saved when `IgnoreHistoryLeadingSpace` is enabled.

Up and down search the persisted history file, newest first. Empty input browses
all entries; otherwise the current input is matched anywhere, ignoring case.
Up cycles past the oldest match to the newest; down past the newest restores the
original input. The history file is read when a new search starts, and its
results are kept in memory while cycling.

Tab opens menu completion and normalizes backslashes to `PathSeparator`.

## Keyboard shortcuts

| `Keys` setting | Default | Action |
|---|---|---|
| `HistoryBackward` | `UpArrow` | Search older matching history |
| `HistoryForward` | `DownArrow` | Search newer matching history |
| `Completion` | `Tab` | Menu completion and path normalization |
| `NormalizePath` | `Ctrl+\` | Normalize backslashes in the current line |
| `BackwardWord` | `Ctrl+LeftArrow` | Move backward one word |
| `ForwardWord` | `Ctrl+RightArrow` | Move forward one word |
| `BackwardKillWord` | `Ctrl+Backspace` | Delete the previous word |
| `KillWord` | `Ctrl+Delete` | Delete the next word |

## Performance and verification

Startup batches PSReadLine settings and stops executable searches after the
first match. History reads are batched and filtering avoids a per-line
PowerShell pipeline. Prompt Git status remains live rather than cached.

Check the commands and history path:

```powershell
Get-Command git, ls, grep, cat
Get-Module PSReadLine -ListAvailable
(Get-PSReadLineOption).HistorySavePath
```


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
