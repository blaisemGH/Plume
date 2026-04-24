<#
.SYNOPSIS
Collapse the previous prompt to a single short symbol after each command (transient prompt).

.DESCRIPTION
Implemented via PSReadLine's PromptText option. After a command is submitted, the just-rendered
prompt is replaced with -Symbol (or the output of -ScriptBlock). The new prompt for the upcoming
input still uses the full Plume rendering.

The success-vs-error coloring uses the value of $? at the time PSReadLine renders the prompt:
green if true, red if false. This is the same heuristic starship and oh-my-posh use.

.PARAMETER Symbol
The collapsed symbol. Defaults to U+276F (❯) which renders without Nerd Fonts.

.PARAMETER ScriptBlock
For full control over the collapsed text, pass a scriptblock returning a string. Overrides Symbol.

.EXAMPLE
Enable-PlumeTransient

.EXAMPLE
Enable-PlumeTransient -Symbol '$'

.EXAMPLE
Enable-PlumeTransient -ScriptBlock { "[$(Get-Date -Format HH:mm)] > " }
#>
function Enable-PlumeTransient {
    [CmdletBinding()]
    param(
        [string]$Symbol = ([string][char]0x276F + ' '),

        [scriptblock]$ScriptBlock,

        [string]$ColorOnSuccess = "`e[38;2;115;195;55m",
        [string]$ColorOnError   = "`e[38;2;220;60;60m"
    )

    if (-not (Get-Module PSReadLine -ErrorAction SilentlyContinue)) {
        throw "Enable-PlumeTransient requires PSReadLine. Import it first."
    }

    # Stash the prior PromptText so Disable can restore it.
    try {
        $script:PlumeTransientPrior = (Get-PSReadLineOption).PromptText
    } catch {
        $script:PlumeTransientPrior = $null
    }

    # Build the two colored variants of the transient prompt. PSReadLine accepts an array of two
    # entries: [0] = on-success, [1] = on-error. It picks based on $?.
    $body = if ($ScriptBlock) { (& $ScriptBlock) } else { $Symbol }
    $reset = "`e[0m"
    $script:PlumeTransientActive = $true
    Set-PSReadLineOption -PromptText @(
        ($ColorOnSuccess + $body + $reset),
        ($ColorOnError   + $body + $reset)
    )
}
