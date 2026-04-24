<#
.SYNOPSIS
Configure the multiline-prompt connector glyphs.

.EXAMPLE
# Use the default box-drawing connectors.
Set-PlumeMultilineConnector -Default

.EXAMPLE
# Use rounded corners.
Set-PlumeMultilineConnector -Top ([char]0x256D) -Middle ([char]0x2502) -Bottom ([char]0x2570)
#>
function Set-PlumeMultilineConnector {
    [CmdletBinding(DefaultParameterSetName = 'Default')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Default')]
        [switch]$Default,

        [Parameter(Mandatory, ParameterSetName = 'Custom')]
        [ArgumentCompleter([PlumeSymbolCompleter])]
        [string]$Top,

        [Parameter(Mandatory, ParameterSetName = 'Custom')]
        [ArgumentCompleter([PlumeSymbolCompleter])]
        [string]$Middle,

        [Parameter(Mandatory, ParameterSetName = 'Custom')]
        [ArgumentCompleter([PlumeSymbolCompleter])]
        [string]$Bottom
    )

    if ($PSCmdlet.ParameterSetName -eq 'Default') {
        [PlumeConfig]::SetMultilineConnector()
    } else {
        [PlumeConfig]::SetMultilineConnector($Top, $Middle, $Bottom)
    }
}
