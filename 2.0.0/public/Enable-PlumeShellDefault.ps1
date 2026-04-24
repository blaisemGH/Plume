<#
.SYNOPSIS
Apply Plume's opt-in PSReadLine defaults: tab menu-completion, history search, custom palette.

.DESCRIPTION
This is the legacy 1.0.3 import-time behavior, now opt-in. Call this in your $PROFILE if you
want Plume to also reconfigure your PSReadLine setup. Or set
`$env:PLUME_CONFIGURE_PSREADLINE = '1'` before Import-Module to apply automatically.

.PARAMETER Quiet
Suppress informational output.
#>
function Enable-PlumeShellDefault {
    [CmdletBinding()]
    param(
        [switch]$Quiet
    )

    if (-not (Get-Module PSReadLine -ErrorAction SilentlyContinue)) {
        if (-not $Quiet) { Write-Warning "PSReadLine is not loaded; skipping." }
        return
    }
    if ($env:SHELL -match 'zsh') {
        if (-not $Quiet) { Write-Warning "Detected zsh; skipping PSReadLine reconfiguration." }
        return
    }

    Set-PSReadLineKeyHandler -Key Tab             -Function MenuComplete
    Set-PSReadLineOption     -BellStyle           None
    Set-PSReadLineKeyHandler -Key UpArrow         -Function PreviousHistory
    Set-PSReadLineKeyHandler -Key DownArrow       -Function NextHistory
    Set-PSReadLineKeyHandler -Key Ctrl+UpArrow    -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key Ctrl+DownArrow  -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key Ctrl+u          -Function RevertLine
    Set-PSReadLineKeyHandler -Key Ctrl+e          -Function EndOfLine

    $version = Get-Module PSReadLine | Select-Object -ExpandProperty Version
    if ($version -ge [Version]'2.0') {
        Set-PSReadLineOption -Colors @{
            'Variable'           = "$([char]0x1b)[38;2;115;195;255m"
            'Operator'           = "$([char]0x1b)[38;2;60;110;235m"
            'Comment'            = "$([char]0x1b)[38;2;55;110;165m"
            'ContinuationPrompt' = "$([char]0x1b)[38;2;115;195;55m"
            'Member'             = "$([char]0x1b)[38;2;255;166;77m"
            'Number'             = "$([char]0x1b)[38;2;156;241;203m"
            'Type'               = "$([char]0x1b)[38;2;204;51;255m"
            'Command'            = "$([char]0x1b)[38;2;255;255;102m"
            'Default'            = "$([char]0x1b)[1;38;2;145;200;180m"
            'Keyword'            = "$([char]0x1b)[38;2;203;1;67m"
            'Error'              = "$([char]0x1b)[103;91m"
            'Selection'          = "$([char]0x1b)[7m"
            'String'             = "$([char]0x1b)[38;2;215;215;180m"
            'Parameter'          = "$([char]0x1b)[38;2;255;155;195m"
        }
    }

    if (-not $Quiet) { Write-Verbose "Plume shell defaults applied." }
}

# Backward-compatibility alias for the pre-2.0.0 name. Removed in a future major version.
Set-Alias -Name Enable-PSPromptShellDefaults -Value Enable-PlumeShellDefault
Set-Alias -Name Enable-PSPromptShellDefault  -Value Enable-PlumeShellDefault
