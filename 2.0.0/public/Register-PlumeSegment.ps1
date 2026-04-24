<#
.SYNOPSIS
Register a prompt segment from another module. The formal cross-module API.

.DESCRIPTION
This is the recommended way for one module to add a segment to Plume. It guarantees the
segment carries an Owner field and a stable Label so other modules can locate and mutate it
via Get-PlumeSegment / Update-PlumeSegment.

.PARAMETER Owner
The name of the module registering this segment (e.g., 'KubectlUtils'). Stored on the segment
and prefixed onto the label if Label does not already start with it.

.PARAMETER Label
A short identifier for this segment, unique within the Owner. The full effective label becomes
"$Owner.$Label" unless Label already contains a dot.

.PARAMETER ContentFunction
The scriptblock that produces the segment's text. Receives the resolved ANSI prefix as $args[0].

.EXAMPLE
Register-PlumeSegment -Owner KubectlUtils -Label Context -ContentFunction { (kubectl config current-context) } -Alignment Right
#>
function Register-PlumeSegment {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Owner,

        [Parameter(Mandatory)]
        [string]$Label,

        [Parameter(Mandatory)]
        [scriptblock]$ContentFunction,

        [PlumeAlignment]$Alignment = 'Left',

        [ArgumentCompleter([PlumeColorCompleter])]
        [object]$ForegroundColor,

        [ArgumentCompleter([PlumeColorCompleter])]
        [object]$BackgroundColor,

        [string]$ItemSeparator,
        [AnsiEffectsFlags]$AnsiEffects,
        [switch]$DoNotRecalculateContentValue,
        [string]$Group = '0',
        [int]$ItemPosition,
        [int]$LineToPrintOn = 1,
        [switch]$NoGroup,
        [bool]$HideIfEmpty = $true,
        [object]$CacheKey,
        [int]$CacheTtlSeconds = 0
    )

    $effectiveLabel = if ($Label -match '\.') { $Label } else { "$Owner.$Label" }

    # Forward to Add-PlumeTemplateItem with Owner/Label injected.
    $forward = @{} + $PSBoundParameters
    [void]$forward.Remove('Owner')
    $forward['Label'] = $effectiveLabel
    $forward['Owner'] = $Owner

    Add-PlumeTemplateItem @forward
}
