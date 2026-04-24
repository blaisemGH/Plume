<#
.SYNOPSIS
Apply a curated Plume look in one call.

.DESCRIPTION
Three styles:
  Powerline - two-line, Nerd Font chevrons, colored backgrounds, transient-ready (default).
  Minimal   - single line, foreground colors only, ASCII separators.
  Classic   - matches the 1.0.x default templates.ps1 layout.

By default Powerline is used and the Nerd Font vocabulary is detected automatically.

.PARAMETER Style
Powerline | Minimal | Classic. Default: Powerline.

.PARAMETER NerdFont
Force the Nerd Font symbol vocabulary regardless of detection.

.PARAMETER NoNerdFont
Force the ASCII fallback symbol vocabulary regardless of detection.

.PARAMETER IncludeTransient
Also call Enable-PlumeTransient.

.PARAMETER Force
Reset existing Plume configuration even if it has user-registered segments.

.EXAMPLE
Use-PlumeDefault

.EXAMPLE
Use-PlumeDefault -Style Minimal -NoNerdFont
#>
function Use-PlumeDefault {
    [CmdletBinding()]
    param(
        [ValidateSet('Powerline', 'Minimal', 'Classic')]
        [string]$Style = 'Powerline',

        [switch]$NerdFont,

        [switch]$NoNerdFont,

        [switch]$IncludeTransient,

        [switch]$Force
    )

    if ($NerdFont -and $NoNerdFont) {
        throw "-NerdFont and -NoNerdFont are mutually exclusive."
    }

    $useNf = if ($NerdFont) { $true }
             elseif ($NoNerdFont) { $false }
             else { Test-PlumeNerdFontSupport }

    # Build a splat so we forward exactly one of the two switches to Add-PlumePreset
    # (avoids the buggy "-NerdFont:$true -NoNerdFont:$false" pattern where both are passed
    # and the if/elseif evaluation order silently picks one).
    $nfArg = if ($useNf) { @{ NerdFont = $true } } else { @{ NoNerdFont = $true } }

    if (-not $Force -and ([PlumeConfig]::PromptConfigsLeft.Count -gt 1 -or [PlumeConfig]::PromptConfigsRight.Count -gt 0)) {
        # The "1" tolerance accounts for the auto-installed -1 default segment.
        Write-Warning "Plume already has segments registered. Pass -Force to clear them and apply '$Style'."
        return
    }
    [PlumeConfig]::Reset()

    switch ($Style) {
        'Powerline' {
            [PlumeConfig]::SetMultilineConnector()
            [PlumeConfig]::NoItemsOnLastLine = $true
            [PlumeConfig]::DefaultPromptBeckon = ' ' + [char]0x276F + ' '
            [PlumeConfig]::UseDefaultGroupMarkers([PlumeAlignment]::Left)

            # Left side: PSVersion, CurrentDir, GitBranch (line 2)
            Add-PlumePreset -Name PSVersion  @nfArg
            Add-PlumePreset -Name CurrentDir @nfArg
            Add-PlumePreset -Name GitBranch  @nfArg

            # Right side: RunDuration then Timestamp (status info that doesn't
            # interrupt your typing area)
            Add-PlumePreset -Name RunDuration @nfArg -Override @{ Alignment = 'Right' }
            Add-PlumePreset -Name Timestamp   @nfArg -Override @{ Alignment = 'Right' }
        }
        'Minimal' {
            [PlumeConfig]::DefaultPromptBeckon = ' ' + [char]0x276F + ' '
            Add-PlumePreset -Name CurrentDir @nfArg -Override @{
                BackgroundColor = $null
                ItemSeparator = ''
                ForegroundColor = 'DeepSkyBlue'
            }
            Add-PlumePreset -Name GitBranch @nfArg -Override @{
                LineToPrintOn = 1
                ForegroundColor = 'Orchid'
            }
        }
        'Classic' {
            [PlumeConfig]::SetMultilineConnector()
            Add-PlumePreset -Name PSVersion  @nfArg
            Add-PlumePreset -Name CurrentDir @nfArg
            Add-PlumePreset -Name GitBranch  @nfArg
        }
    }

    if ($IncludeTransient) {
        Enable-PlumeTransient
    }

    Write-Verbose "Applied '$Style' style with NerdFont=$useNf."
}

# Backward-compatibility alias for the pre-2.0.0 name. Removed in a future major version.
Set-Alias -Name Use-PSPromptDefaults -Value Use-PlumeDefault
Set-Alias -Name Use-PSPromptDefault  -Value Use-PlumeDefault
