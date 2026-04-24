<#
.SYNOPSIS
Look up a registered prompt segment by Label or Owner.

.DESCRIPTION
Returns the live Plume object so cross-module integrations can inspect or mutate it via
Update-PlumeSegment. With no parameters returns all segments.
#>
function Get-PlumeSegment {
    [CmdletBinding()]
    [OutputType([Plume])]
    param(
        [ArgumentCompleter([PlumeLabelCompleter])]
        [string]$Label,

        [ArgumentCompleter([PlumeOwnerCompleter])]
        [string]$Owner
    )

    $all = @(
        [PlumeConfig]::PromptConfigsLeft.Values
        [PlumeConfig]::PromptConfigsRight.Values
    )

    $filtered = $all
    if ($Label) {
        $filtered = $filtered | Where-Object { $_.Label -ieq $Label }
    }
    if ($Owner) {
        $filtered = $filtered | Where-Object { $_.Owner -ieq $Owner }
    }
    return $filtered
}
