<#
.SYNOPSIS
Render a visual preview of one or more built-in Plume presets.

.DESCRIPTION
Builds each requested preset against a temporary, isolated [PlumeConfig] state and prints
the rendered output line, then restores the previous state. Useful for browsing the available
preset library before committing to one with Add-PlumePreset / Use-PlumeDefault.

For each preset, both the NerdFont and the ASCII variants are rendered side by side so you
can see how the preset will look depending on terminal font availability.

This cmdlet does not modify your active prompt configuration.

.PARAMETER Name
The preset(s) to preview. Tab-completes from the registered preset list. If omitted, all
presets are previewed.

.EXAMPLE
Show-PlumePreset

.EXAMPLE
Show-PlumePreset -Name CurrentDir, GitBranch
#>
function Show-PlumePreset {
    [CmdletBinding()]
    param(
        [ArgumentCompleter([PlumePresetNameCompleter])]
        [string[]]$Name
    )

    $allPresets = $script:PlumePresetNames
    $toShow = if ($Name) {
        foreach ($n in $Name) {
            if ($n -notin $allPresets) {
                Write-Warning "Unknown preset '$n'. Known: $($allPresets -join ', ')"
                continue
            }
            $n
        }
    } else {
        $allPresets
    }
    if (-not $toShow) { return }

    # Snapshot current state so previewing doesn't trash the user's prompt.
    $savedLeft  = [PlumeConfig]::PromptConfigsLeft
    $savedRight = [PlumeConfig]::PromptConfigsRight

    try {
        $reset = "`e[0m"
        foreach ($preset in $toShow) {
            foreach ($variant in @(
                @{ Label = 'NerdFont'; UseNerdFont = $true },
                @{ Label = 'ASCII   '; UseNerdFont = $false }
            )) {
                # Reset to a clean slate per render so segments don't accumulate.
                [PlumeConfig]::PromptConfigsLeft  = [System.Collections.Generic.SortedDictionary[int,Plume]]::new()
                [PlumeConfig]::PromptConfigsRight = [System.Collections.Generic.SortedDictionary[int,Plume]]::new()

                $factory = $script:PlumePresets[$preset]
                $params = & $factory $variant.UseNerdFont @{}
                # Force LineToPrintOn = 1 so multi-line presets (GitBranch defaults to 2) preview inline.
                $params['LineToPrintOn'] = 1
                $params['NoGroup'] = $true
                [PlumeConfig]::AddTemplate($params)

                $rendered = ''
                foreach ($entry in [PlumeConfig]::PromptConfigsLeft.Values) {
                    $body = ''
                    try {
                        $ansiArg = $reset + $entry.AnsiFormat
                        $body = (& $entry.Content $ansiArg) -join ''
                    } catch {
                        $body = "<error: $($_.Exception.Message)>"
                    }
                    $rendered += $reset + $entry.BeginningText + $entry.AnsiFormat + $body + $entry.EndingText + $reset
                }
                Write-Host ('{0,-12} [{1}] ' -f $preset, $variant.Label) -NoNewline
                Write-Host $rendered
            }
        }
    } finally {
        [PlumeConfig]::PromptConfigsLeft  = $savedLeft
        [PlumeConfig]::PromptConfigsRight = $savedRight
    }
}
