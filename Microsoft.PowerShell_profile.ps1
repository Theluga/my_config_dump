# ===== 1. UTF-8 and Envs =====
$OutputEncoding = [Console]::InputEncoding =
	[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

$env:LANG = "C.UTF-8"
$env:PSNativeCommandArgumentPassing = 'Standard' # make PowerShell more linux like


# ===== 2. Native ANSI Single-Line Prompt =====
$script:CachedGitInfo = ''

function prompt {
	$esc = [char]27
	$reset = "$esc[0m"
	$blue = "$esc[38;5;39m"
	$green = "$esc[38;5;114m"
	$yellow = "$esc[38;5;220m"
	$red = "$esc[38;5;203m"
	$cyan = "$esc[38;5;81m"
	$orange = "$esc[38;5;208m"
	$pink = "$esc[38;5;212m"

	$path = (Get-Location).Path.Replace('\', '/')

	# Generate symbols at runtime to avoid encoding issues.
	$gitIcon = [char]0xE0A0
	$promptIcon = [char]0x276F
	$upIcon = [char]0x2191
	$downIcon = [char]0x2193

	$script:CachedGitInfo = ''

	# Run every prompt so Git state updates immediately.
	if (Get-Command git -CommandType Application -ErrorAction SilentlyContinue) {
		$status = @(
			git status --porcelain=v1 --branch --untracked-files=normal 2>$null
		)

		if ($LASTEXITCODE -eq 0 -and $status.Count -gt 0) {
			$branchLine = $status | Select-Object -First 1
			$fileLines = @($status | Select-Object -Skip 1)

			$ahead = 0
			$behind = 0

			$stagedDeleted = 0
			$unstagedDeleted = 0
			$unstagedModified = 0
			$stagedModified = 0
			$stagedAdded = 0
			$untracked = 0
			$conflicted = 0
			$stagedOther = 0
			$unstagedOther = 0

			if ($branchLine -match '^## (.+)$') {
				$branchDetails = $Matches[1]

				if ($branchDetails -match '\bahead (\d+)') {
					$ahead = [int]$Matches[1]
				}

				if ($branchDetails -match '\bbehind (\d+)') {
					$behind = [int]$Matches[1]
				}

				# Remove upstream and ahead/behind details.
				$branch = $branchDetails -replace '\.\.\..*$', ''
				$branch = $branch -replace '\s+\[.*\]$', ''

				# Detached HEAD: show short commit hash.
				if ($branch -match '^HEAD(?:\s|$)') {
					$hash = git rev-parse --short HEAD 2>$null

					if ($LASTEXITCODE -eq 0 -and $hash) {
						$branch = $hash
					}
				}

				foreach ($entry in $fileLines) {
					if ($entry.Length -lt 2) {
						continue
					}

					$xy = $entry.Substring(0, 2)
					$indexStatus = $xy[0]
					$worktreeStatus = $xy[1]

					# Untracked file.
					if ($xy -eq '??') {
						$untracked++
						continue
					}

					# Merge conflict.
					if ($xy -match '^(DD|AU|UD|UA|DU|AA|UU)$') {
						$conflicted++
						continue
					}

					# First column: staged/index state.
					switch ($indexStatus) {
						'D' {
							$stagedDeleted++
						}

						'M' {
							$stagedModified++
						}

						'A' {
							$stagedAdded++
						}

						'R' {
							$stagedOther++
						}

						'C' {
							$stagedOther++
						}
					}

					# Second column: unstaged/worktree state.
					switch ($worktreeStatus) {
						'D' {
							$unstagedDeleted++
						}

						'M' {
							$unstagedModified++
						}

						'T' {
							$unstagedOther++
						}
					}
				}

				$hasChanges = (
					$stagedDeleted -gt 0 -or
					$unstagedDeleted -gt 0 -or
					$unstagedModified -gt 0 -or
					$stagedModified -gt 0 -or
					$stagedAdded -gt 0 -or
					$untracked -gt 0 -or
					$conflicted -gt 0 -or
					$stagedOther -gt 0 -or
					$unstagedOther -gt 0
				)

				# Branch remains yellow while file changes exist.
				$branchColor = if ($hasChanges) {
					$yellow
				} else {
					$green
				}

				$aheadInfo = ''
				$stateInfo = ''
				$behindInfo = ''

				# Ahead always immediately after branch.
				if ($ahead -gt 0) {
					$aheadInfo = " ${cyan}$upIcon$($ahead)$reset"
				}

				# 1. Staged deletion: green.
				if ($stagedDeleted -gt 0) {
					$stateInfo += " ${green}-$($stagedDeleted)$reset"
				}

				# 2. Unstaged deletion: red.
				if ($unstagedDeleted -gt 0) {
					$stateInfo += " ${red}-$($unstagedDeleted)$reset"
				}

				# 3. Unstaged modification: yellow.
				if ($unstagedModified -gt 0) {
					$stateInfo += " ${yellow}~$($unstagedModified)$reset"
				}

				# 4. Staged modification: green.
				if ($stagedModified -gt 0) {
					$stateInfo += " ${green}~$($stagedModified)$reset"
				}

				# 5. Staged addition: green.
				if ($stagedAdded -gt 0) {
					$stateInfo += " ${green}+$($stagedAdded)$reset"
				}

				# 6. Untracked addition: yellow.
				if ($untracked -gt 0) {
					$stateInfo += " ${yellow}?$($untracked)$reset"
				}

				# Renamed/copied staged files.
				if ($stagedOther -gt 0) {
					$stateInfo += " ${green}>$($stagedOther)$reset"
				}

				# Worktree type changes.
				if ($unstagedOther -gt 0) {
					$stateInfo += " ${yellow}~$($unstagedOther)$reset"
				}

				# Conflicts remain red.
				if ($conflicted -gt 0) {
					$stateInfo += " ${red}!$($conflicted)$reset"
				}

				# Behind always last and orange.
				if ($behind -gt 0) {
					$behindInfo = " ${orange}$downIcon$($behind)$reset"
				}

				$script:CachedGitInfo =
					" ${branchColor}$gitIcon $branch$reset" +
					$aheadInfo +
					$stateInfo +
					$behindInfo
			}
		}
	}

	"$blue$path$reset$script:CachedGitInfo`n ${pink}$promptIcon$reset "
}
# ===== 3. Functions Aliases and External GNU Utilities =====

function which {
	param(
		[Parameter(Mandatory, Position = 0)]
		[string]$Name
	)

	Get-Command $Name -All -ErrorAction SilentlyContinue |
		ForEach-Object {
			$path = if ($_.Path) { $_.Path } else { $_.Definition }

			if ($path) {
				$path.Replace('\', '/') # -replace '\.exe$', ''
			}
		}
}

$gnu_alias = @('cat', 'grep', 'ls', 'man', 'find', 'cp', 'rm', 'mv')

foreach ($name in $gnu_alias) {
	$cmd = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue |
		   Select-Object -First 1

	if ($cmd) {
		$exe = $cmd.Path.Replace('\', '/')
		Remove-Item "Alias:\$name" -Force -ErrorAction SilentlyContinue
		Remove-Item "Function:\$name" -Force -ErrorAction SilentlyContinue
		Set-Alias -Name $name -Value $exe -Option AllScope
	}
}

# Remove aliases that would override Git functions
Remove-Item Alias:gc  -Force -ErrorAction SilentlyContinue
Remove-Item Alias:gps -Force -ErrorAction SilentlyContinue
Remove-Item Alias:gl  -Force -ErrorAction SilentlyContinue
Remove-Item Alias:gcm -Force -ErrorAction SilentlyContinue

# Git aliases
function g   { git @args }
function gs  { git status --short --branch @args }
function gst { git status @args }
function gd  { git diff @args }
function gds { git diff --staged @args }
function gl  { git log --oneline --decorate -20 @args }
function gpl { git pull @args }
function gps { git push @args }
function gco { git checkout @args }
function gcp { git cherry-pick @args }
function gsw { git switch @args }
function gb  { git branch @args }
function ga  { git add @args }
function gc  { git commit @args }
function gcm { git commit -m @args }


# ===== 4. PSReadLine: Zsh-like Experience =====

Import-Module PSReadLine -ErrorAction SilentlyContinue

# não salvar comandos iniciando com espaço no histórico
Set-PSReadLineOption -AddToHistoryHandler {
	param($line)
	return -not $line.StartsWith(' ')
}

# Persistent history, similar to Zsh
Set-PSReadLineOption -EditMode Emacs
Set-PSReadLineOption -HistorySaveStyle SaveIncrementally
Set-PSReadLineOption -MaximumHistoryCount 50000

# Inline autosuggestions from history
try {
	Set-PSReadLineOption -PredictionSource History
	Set-PSReadLineOption -PredictionViewStyle InlineView
} catch {}

# Syntax highlighting: Nord-inspired colors
Set-PSReadLineOption -Colors @{
	Command   = '#81A1C1'
	Parameter = '#8FBCBB'
	String	= '#A3BE8C'
	Operator  = '#ECEFF4'
	Variable  = '#D8DEE9'
	Number	= '#B48EAD'
	Member	= '#88C0D0'
	Comment   = '#616E88'
	Error	 = '#BF616A'
}


# ===== 5. Substring Search + RAM Cached History =====

$global:PSHistorySearch = @{
	Active	 = $false
	Original   = ''
	Matches	= @()
	Index	  = -1
	LastResult = ''
	AllHistory = $null
}



function Get-CachedHistory {
	$historyPath = (Get-PSReadLineOption).HistorySavePath
	$allHistory = @()

	if ($historyPath -and (Test-Path -LiteralPath $historyPath)) {
		$allHistory = @(
			Get-Content -LiteralPath $historyPath -Encoding UTF8 -ErrorAction SilentlyContinue
		)
	}

	[array]::Reverse($allHistory)
	$global:PSHistorySearch.AllHistory = $allHistory

	return $global:PSHistorySearch.AllHistory
}


function Invoke-SubstringHistorySearch {
	param(
		[ValidateSet('Backward', 'Forward')]
		[string]$Direction
	)

	$line = ''
	$cursor = 0

	[Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState(
		[ref]$line, [ref]$cursor
	)

	$state = $global:PSHistorySearch

	# Continue cycling if the current line is the last search result.
	$continuing = $state.Active -and ($line -ceq $state.LastResult)

	if (-not $continuing) {
		# Loaded once and kept in RAM (no disk lag on arrow keys)
		$allHistory = Get-CachedHistory

		# Empty input means normal chronological history browsing.
		# Otherwise, match the query anywhere in the command.
		if ([string]::IsNullOrEmpty($line)) {
			$matches = $allHistory
		} else {
			$matches = @(
				$allHistory | Where-Object {
					$_.IndexOf(
						$line,
						[System.StringComparison]::OrdinalIgnoreCase
					) -ge 0
				}
			)
		}

		$state.Original = $line
		$state.Matches = @($matches)
		$state.Index = -1
		$state.Active = $true
		$state.LastResult = $line
	}

	if ($state.Matches.Count -eq 0) {
		$state.Active = $false
		return
	}

	if ($Direction -eq 'Backward') {
		# Up: move to older matching commands.
		$state.Index++

		if ($state.Index -ge $state.Matches.Count) {
			$state.Index = 0
		}
	} else {
		# Down: move toward newer matches.
		$state.Index--

		if ($state.Index -lt 0) {
			$original = $state.Original
			$state.Active = $false
			$state.LastResult = ''

			[Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState(
				[ref]$line, [ref]$cursor
			)

			[Microsoft.PowerShell.PSConsoleReadLine]::Replace(
				0, $line.Length, $original
			)
			return
		}
	}

	$result = $state.Matches[$state.Index]
	$state.LastResult = $result

	[Microsoft.PowerShell.PSConsoleReadLine]::Replace(
		0, $line.Length, $result
	)
}

Set-PSReadLineKeyHandler -Key UpArrow -ScriptBlock {
	param($key, $arg)
	Invoke-SubstringHistorySearch -Direction Backward
}

Set-PSReadLineKeyHandler -Key DownArrow -ScriptBlock {
	param($key, $arg)
	Invoke-SubstringHistorySearch -Direction Forward
}

# ===== Tab Completion + Path Separators =====

Set-PSReadLineOption -CompletionQueryItems 100
# Show all completion candidates without a yes/no prompt.
# Set-PSReadLineOption -CompletionQueryItems ([int]::MaxValue)

# Tab: menu completion, then convert \ to /
Set-PSReadLineKeyHandler -Key Tab -ScriptBlock {
	param($key, $arg)

	[Microsoft.PowerShell.PSConsoleReadLine]::MenuComplete($key, $arg)

	$line = ''
	$cursor = 0

	[Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState(
		[ref]$line, [ref]$cursor
	)

	$updated = $line.Replace('\', '/')

	if ($updated -cne $line) {
		[Microsoft.PowerShell.PSConsoleReadLine]::Replace(
			0, $line.Length, $updated
		)
		[Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition(
			[Math]::Min($cursor, $updated.Length)
		)
	}
}

# Ctrl+\ : convert existing backslashes to forward slashes
Set-PSReadLineKeyHandler -Chord 'Ctrl+\' -ScriptBlock {
	$line = ''
	$cursor = 0

	[Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState(
		[ref]$line, [ref]$cursor
	)

	$updated = $line.Replace('\', '/')

	[Microsoft.PowerShell.PSConsoleReadLine]::Replace(
		0, $line.Length, $updated
	)

	[Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition(
		[Math]::Min($cursor, $updated.Length)
	)
}

# Word navigation and deletion
Set-PSReadLineKeyHandler -Chord 'Ctrl+LeftArrow' -Function BackwardWord
Set-PSReadLineKeyHandler -Chord 'Ctrl+RightArrow' -Function ForwardWord
Set-PSReadLineKeyHandler -Chord 'Ctrl+Backspace' -Function BackwardKillWord
Set-PSReadLineKeyHandler -Chord 'Ctrl+Delete' -Function KillWord
