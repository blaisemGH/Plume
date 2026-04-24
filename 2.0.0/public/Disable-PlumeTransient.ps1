<#
.SYNOPSIS
Disable transient prompt collapse and restore PSReadLine's prior PromptText setting.
#>
function Disable-PlumeTransient {
    [CmdletBinding()]
    param()
    if (-not (Get-Module PSReadLine -ErrorAction SilentlyContinue)) { return }

    if (Get-Variable -Scope Script -Name PlumeTransientPrior -ErrorAction SilentlyContinue) {
        if ($script:PlumeTransientPrior) {
            Set-PSReadLineOption -PromptText $script:PlumeTransientPrior
        } else {
            Set-PSReadLineOption -PromptText '> '
        }
    } else {
        Set-PSReadLineOption -PromptText '> '
    }
    $script:PlumeTransientActive = $false
}
