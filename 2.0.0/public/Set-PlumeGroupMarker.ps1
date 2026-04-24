<#
.SYNOPSIS
Configure group markers for Plume segments.

.EXAMPLE
# Use the default open/close markers (powerline chevrons) for left-aligned items.
Set-PlumeGroupMarker -UseDefault -Alignment Left

.EXAMPLE
# Define custom markers for a named group.
Set-PlumeGroupMarker -Group 'mygroup' -OpenMarker '[' -CloseMarker ']'
#>
function Set-PlumeGroupMarker {
    [CmdletBinding(DefaultParameterSetName = 'Custom')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Default')]
        [switch]$UseDefault,

        [Parameter(Mandatory, ParameterSetName = 'Default')]
        [Parameter(Mandatory, ParameterSetName = 'DefaultWithMarkers')]
        [PlumeAlignment]$Alignment,

        [Parameter(Mandatory, ParameterSetName = 'DefaultWithMarkers')]
        [hashtable]$DefaultMarkers,

        [Parameter(Mandatory, ParameterSetName = 'Custom')]
        [string]$Group,

        [Parameter(Mandatory, ParameterSetName = 'Custom')]
        [string]$OpenMarker,

        [Parameter(Mandatory, ParameterSetName = 'Custom')]
        [string]$CloseMarker
    )

    switch ($PSCmdlet.ParameterSetName) {
        'Default' {
            [PlumeConfig]::UseDefaultGroupMarkers($Alignment)
        }
        'DefaultWithMarkers' {
            [PlumeConfig]::SetDefaultGroupMarkers($Alignment, $DefaultMarkers)
        }
        'Custom' {
            [PlumeConfig]::AddGroupMarkerMap($Group, $OpenMarker, $CloseMarker)
        }
    }
}

# Backward-compatibility alias for the pre-2.0.0 name. Removed in a future major version.
Set-Alias -Name Set-PSPromptGroupMarkers -Value Set-PlumeGroupMarker
Set-Alias -Name Set-PSPromptGroupMarker  -Value Set-PlumeGroupMarker
