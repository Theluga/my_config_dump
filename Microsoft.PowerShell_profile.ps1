# ===== Configuration =====
$script:ProfileConfig = @{
	Lang = 'C.UTF-8'
	NativeArgumentPassing = 'Standard'
	PathSeparator = '/'
	GnuUtilities = @('cat', 'grep', 'ls', 'man', 'find', 'cp', 'rm', 'mv')
	NativeUtilityColor = 'auto'
	GitColor = 'auto'
	GitLogCount = 20
	PromptColors = @{
		Blue = 39
		Green = 114
		Yellow = 220
		Red = 203
		Cyan = 81
		Orange = 208
		Pink = 212
	}
	PromptIcons = @{
		Git = [char]0xE0A0
		Prompt = [char]0x276F
		Up = [char]0x2191
		Down = [char]0x2193
	}
	EditMode = 'Emacs'
	HistorySaveStyle = 'SaveIncrementally'
	MaximumHistoryCount = 50000
	IgnoreHistoryLeadingSpace = $true
	PredictionSource = 'History'
	PredictionViewStyle = 'InlineView'
	CompletionQueryItems = 100
	SyntaxColors = @{
		Command   = '#81A1C1'
		Parameter = '#8FBCBB'
		String    = '#A3BE8C'
		Operator  = '#ECEFF4'
		Variable  = '#D8DEE9'
		Number    = '#B48EAD'
		Member    = '#88C0D0'
		Comment   = '#616E88'
		Error     = '#BF616A'
	}
	Keys = @{
		HistoryBackward = 'UpArrow'
		HistoryForward = 'DownArrow'
		Completion = 'Tab'
		NormalizePath = 'Ctrl+\'
		BackwardWord = 'Ctrl+LeftArrow'
		ForwardWord = 'Ctrl+RightArrow'
		BackwardKillWord = 'Ctrl+Backspace'
		KillWord = 'Ctrl+Delete'
	}
}

# ===== 1. UTF-8 and Envs =====
$OutputEncoding = [Console]::InputEncoding =
	[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

$env:LANG = $script:ProfileConfig.Lang
$env:PSNativeCommandArgumentPassing = $script:ProfileConfig.NativeArgumentPassing # make PowerShell more linux like


# ===== 2. Native ANSI Single-Line Prompt =====
$script:CachedGitInfo = ''

function prompt {
	$esc = [char]27
	$reset = "$esc[0m"
	$colors = $script:ProfileConfig.PromptColors
	$blue = "$esc[38;5;$($colors.Blue)m"
	$green = "$esc[38;5;$($colors.Green)m"
	$yellow = "$esc[38;5;$($colors.Yellow)m"
	$red = "$esc[38;5;$($colors.Red)m"
	$cyan = "$esc[38;5;$($colors.Cyan)m"
	$orange = "$esc[38;5;$($colors.Orange)m"
	$pink = "$esc[38;5;$($colors.Pink)m"

	$path = (Get-Location).Path.Replace('\', $script:ProfileConfig.PathSeparator)

	$gitIcon = $script:ProfileConfig.PromptIcons.Git
	$promptIcon = $script:ProfileConfig.PromptIcons.Prompt
	$upIcon = $script:ProfileConfig.PromptIcons.Up
	$downIcon = $script:ProfileConfig.PromptIcons.Down

	$script:CachedGitInfo = ''

	# Run every prompt so Git state updates immediately.
	if (Get-Command git -CommandType Application -TotalCount 1 -ErrorAction SilentlyContinue) {
		$status = @(
			git status --porcelain=v1 --branch --untracked-files=normal 2>$null
		)

		if ($LASTEXITCODE -eq 0 -and $status.Count -gt 0) {
			$branchLine = $status[0]
			$fileLines = @()
			if ($status.Count -gt 1) {
				$fileLines = $status[1..($status.Count - 1)]
			}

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
				$path.Replace('\', $script:ProfileConfig.PathSeparator) # -replace '\.exe$', ''
			}
		}
}

$gnu_alias = $script:ProfileConfig.GnuUtilities

foreach ($name in $gnu_alias) {
	$cmd = Get-Command $name -CommandType Application -TotalCount 1 -ErrorAction SilentlyContinue

	if ($cmd) {
		$exe = $cmd.Path.Replace('\', $script:ProfileConfig.PathSeparator)
		Remove-Item "Alias:\$name", "Function:\$name" -Force -ErrorAction SilentlyContinue
		switch ($name) {
			'ls' {
				$script:GnuLsExecutable = $exe
				function ls { & $script:GnuLsExecutable "--color=$($script:ProfileConfig.NativeUtilityColor)" @args }
			}
			'grep' {
				$script:GnuGrepExecutable = $exe
				function grep {
					begin {
						$executable = $script:GnuGrepExecutable
						$colorArgument = "--color=$($script:ProfileConfig.NativeUtilityColor)"
						$nativeArgs = $args
						$pipeline = { & $executable $colorArgument @nativeArgs }.GetNewClosure().GetSteppablePipeline($MyInvocation.CommandOrigin)
						$pipeline.Begin($MyInvocation.ExpectingInput, $ExecutionContext)
					}
					process { $pipeline.Process($_) }
					end { $pipeline.End() }
				}
			}
			default {
				Set-Alias -Name $name -Value $exe -Option AllScope
			}
		}
	}
}

# Add a session-only Git setting without replacing existing environment entries.
$gitConfigCount = 0
if ($env:GIT_CONFIG_COUNT -and
	(-not [int]::TryParse($env:GIT_CONFIG_COUNT, [ref]$gitConfigCount) -or
	 $gitConfigCount -lt 0 -or $gitConfigCount -eq [int]::MaxValue)) {
	Write-Error 'Cannot enable Git color: GIT_CONFIG_COUNT is invalid.'
} else {
	$gitColorConfigured = $false
	if ($gitConfigCount -gt 0) {
		$gitColorIndex = $gitConfigCount - 1
		$lastGitConfigKey = [Environment]::GetEnvironmentVariable("GIT_CONFIG_KEY_$gitColorIndex", 'Process')
		$lastGitConfigValue = [Environment]::GetEnvironmentVariable("GIT_CONFIG_VALUE_$gitColorIndex", 'Process')
		$gitColorConfigured = $lastGitConfigKey -eq 'color.ui' -and $lastGitConfigValue -eq $script:ProfileConfig.GitColor
	}
	if (-not $gitColorConfigured) {
		[Environment]::SetEnvironmentVariable("GIT_CONFIG_KEY_$gitConfigCount", 'color.ui', 'Process')
		[Environment]::SetEnvironmentVariable("GIT_CONFIG_VALUE_$gitConfigCount", $script:ProfileConfig.GitColor, 'Process')
		$env:GIT_CONFIG_COUNT = [string]($gitConfigCount + 1)
	}
}

# Remove aliases that would override Git functions
Remove-Item Alias:gc, Alias:gps, Alias:gl, Alias:gcm -Force -ErrorAction SilentlyContinue

# Git aliases
function g   { git @args }
function gs  { git status --short --branch @args }
function gst { git status @args }
function gd  { git diff @args }
function gds { git diff --staged @args }
function gl  { git log --oneline --decorate "-$($script:ProfileConfig.GitLogCount)" @args }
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

# Persistent history, similar to Zsh.
Set-PSReadLineOption -EditMode $script:ProfileConfig.EditMode -HistorySaveStyle $script:ProfileConfig.HistorySaveStyle -MaximumHistoryCount $script:ProfileConfig.MaximumHistoryCount -CompletionQueryItems $script:ProfileConfig.CompletionQueryItems -AddToHistoryHandler {
	param($line)
	return -not $script:ProfileConfig.IgnoreHistoryLeadingSpace -or -not $line.StartsWith(' ')
}

# Autosuggestions
try {
	Set-PSReadLineOption -PredictionSource $script:ProfileConfig.PredictionSource
	Set-PSReadLineOption -PredictionViewStyle $script:ProfileConfig.PredictionViewStyle
} catch {}

# Syntax highlighting: Nord-inspired colors
Set-PSReadLineOption -Colors $script:ProfileConfig.SyntaxColors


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
		$allHistory = @((Get-Content -LiteralPath $historyPath -Encoding UTF8 -ReadCount 0 -ErrorAction SilentlyContinue))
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
				@($allHistory).Where({
					$_.IndexOf(
						$line,
						[System.StringComparison]::OrdinalIgnoreCase
					) -ge 0
				})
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

Set-PSReadLineKeyHandler -Key $script:ProfileConfig.Keys.HistoryBackward -ScriptBlock {
	param($key, $arg)
	Invoke-SubstringHistorySearch -Direction Backward
}

Set-PSReadLineKeyHandler -Key $script:ProfileConfig.Keys.HistoryForward -ScriptBlock {
	param($key, $arg)
	Invoke-SubstringHistorySearch -Direction Forward
}

# ===== Tab Completion + Path Separators =====

# Menu completion followed by path normalization
Set-PSReadLineKeyHandler -Key $script:ProfileConfig.Keys.Completion -ScriptBlock {
	param($key, $arg)

	[Microsoft.PowerShell.PSConsoleReadLine]::MenuComplete($key, $arg)

	$line = ''
	$cursor = 0

	[Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState(
		[ref]$line, [ref]$cursor
	)

	$updated = $line.Replace('\', $script:ProfileConfig.PathSeparator)

	if ($updated -cne $line) {
		[Microsoft.PowerShell.PSConsoleReadLine]::Replace(
			0, $line.Length, $updated
		)
		[Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition(
			[Math]::Min($cursor, $updated.Length)
		)
	}
}

# Normalize existing backslashes in the current line
Set-PSReadLineKeyHandler -Chord $script:ProfileConfig.Keys.NormalizePath -ScriptBlock {
	$line = ''
	$cursor = 0

	[Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState(
		[ref]$line, [ref]$cursor
	)

	$updated = $line.Replace('\', $script:ProfileConfig.PathSeparator)

	[Microsoft.PowerShell.PSConsoleReadLine]::Replace(
		0, $line.Length, $updated
	)

	[Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition(
		[Math]::Min($cursor, $updated.Length)
	)
}

# Word navigation and deletion
Set-PSReadLineKeyHandler -Chord $script:ProfileConfig.Keys.BackwardWord -Function BackwardWord
Set-PSReadLineKeyHandler -Chord $script:ProfileConfig.Keys.ForwardWord -Function ForwardWord
Set-PSReadLineKeyHandler -Chord $script:ProfileConfig.Keys.BackwardKillWord -Function BackwardKillWord
Set-PSReadLineKeyHandler -Chord $script:ProfileConfig.Keys.KillWord -Function KillWord
