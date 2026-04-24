<#
.SYNOPSIS
Reset all Plume configuration to defaults. Useful for tests and for starting over interactively.
#>
function Reset-PlumeConfig {
    [CmdletBinding()]
    param()
    [PlumeConfig]::Reset()
    [PlumeCache]::Clear()
}
