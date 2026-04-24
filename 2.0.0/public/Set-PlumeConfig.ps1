<#
.SYNOPSIS
Set global Plume configuration toggles.
#>
function Set-PlumeConfig {
    [CmdletBinding()]
    param(
        # If set, the multiline-connector will not emit an "OpenLastLine" symbol on the final line.
        [switch]$NoItemsOnLastLine,

        # The trailing string after all segments (e.g., '> ').
        [string]$DefaultPromptBeckon,

        # Spaces inserted between item separators (powerline-style spacing). 0 disables.
        [int]$SpacesBetweenItemSeparators,

        # Used together with SpacesBetweenItemSeparators to color the gap correctly.
        [string]$TerminalBackgroundColor,

        # How many blank lines to insert above the prompt.
        [int]$EmptyLinesToPrecedePromptline
    )

    if ($PSBoundParameters.ContainsKey('NoItemsOnLastLine')) {
        [PlumeConfig]::NoItemsOnLastLine = [bool]$NoItemsOnLastLine
    }
    if ($PSBoundParameters.ContainsKey('DefaultPromptBeckon')) {
        [PlumeConfig]::DefaultPromptBeckon = $DefaultPromptBeckon
    }
    if ($PSBoundParameters.ContainsKey('EmptyLinesToPrecedePromptline')) {
        [PlumeConfig]::EmptyLinesToPrecedePromptline = $EmptyLinesToPrecedePromptline
    }
    if ($PSBoundParameters.ContainsKey('TerminalBackgroundColor')) {
        $parsed = [ColorRGB]::TryParseString($TerminalBackgroundColor)
        if ($parsed) {
            [PlumeConfig]::TerminalBackgroundColor = $parsed.ToString()
        } else {
            Write-Warning "Could not parse TerminalBackgroundColor '$TerminalBackgroundColor'; leaving unchanged."
        }
    }
    if ($PSBoundParameters.ContainsKey('SpacesBetweenItemSeparators')) {
        $bg = [PlumeConfig]::TerminalBackgroundColor
        [PlumeConfig]::SetSpaceBetweenItemSeparators($SpacesBetweenItemSeparators, $bg)
    }
}
