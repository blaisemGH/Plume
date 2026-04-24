<#
.SYNOPSIS
Mutate a registered segment in place.

.DESCRIPTION
The blessed alternative to grovelling into [PlumeConfig]::PromptConfigsLeft / Right. Other
modules use this to override another module's segment (e.g., RCloudDevTools wraps KubectlUtils's
context segment).

Pipe input from Get-PlumeSegment.

.EXAMPLE
Get-PlumeSegment -Label 'KubectlUtils.Context' |
    Update-PlumeSegment -Content { "kube: $(kubectl config current-context)" }

.EXAMPLE
Get-PlumeSegment -Owner 'GcpUtils' |
    Update-PlumeSegment -ForegroundColor 'White' -BackgroundColor '20;90;169'
#>
function Update-PlumeSegment {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [Plume]$Segment,

        [scriptblock]$Content,
        [string]$BeginningText,
        [string]$EndingText,
        [string]$AnsiFormat,

        [ArgumentCompleter([PlumeColorCompleter])]
        [object]$ForegroundColor,

        [ArgumentCompleter([PlumeColorCompleter])]
        [object]$BackgroundColor,

        [AnsiEffectsFlags]$AnsiEffects,
        [string]$ItemSeparator,

        [ArgumentCompleter([PlumeLabelCompleter])]
        [string]$Label,

        [Nullable[int]]$LineToPrintOn,
        [Nullable[bool]]$HideIfEmpty,
        [object]$CacheKey,
        [Nullable[int]]$CacheTtlSeconds
    )
    process {
        if ($PSBoundParameters.ContainsKey('Content')) {
            $Segment.Content = $Content
            $Segment.RawContent = $Content
        }
        if ($PSBoundParameters.ContainsKey('BeginningText')) {
            $Segment.BeginningText = $BeginningText
            $Segment.PlaceholderBeginningText = $BeginningText
        }
        if ($PSBoundParameters.ContainsKey('EndingText')) {
            $Segment.EndingText = $EndingText
            $Segment.PlaceholderEndingText = $EndingText
        }
        if ($PSBoundParameters.ContainsKey('ItemSeparator'))   { $Segment.ItemSeparator = $ItemSeparator }
        if ($PSBoundParameters.ContainsKey('Label'))           { $Segment.Label = $Label }
        if ($PSBoundParameters.ContainsKey('LineToPrintOn'))   { $Segment.LineToPrintOn = $LineToPrintOn }
        if ($PSBoundParameters.ContainsKey('HideIfEmpty'))     { $Segment.HideIfEmpty = $HideIfEmpty }
        if ($PSBoundParameters.ContainsKey('CacheKey'))        { $Segment.CacheKey = $CacheKey }
        if ($PSBoundParameters.ContainsKey('CacheTtlSeconds')) { $Segment.CacheTtlSeconds = $CacheTtlSeconds }

        # Color/effects mutation: rebuild the AnsiFormat using the same code path as
        # PlumeTemplate. Direct -AnsiFormat takes precedence if also passed.
        $hasFg     = $PSBoundParameters.ContainsKey('ForegroundColor')
        $hasBg     = $PSBoundParameters.ContainsKey('BackgroundColor')
        $hasEffect = $PSBoundParameters.ContainsKey('AnsiEffects')
        if ($hasFg -or $hasBg -or $hasEffect) {
            # Build a throwaway PlumeTemplate just to reuse FormatColorAsAnsi.
            $stub = @{
                ForegroundColor = if ($hasFg) { $ForegroundColor } else { $null }
                BackgroundColor = if ($hasBg) { $BackgroundColor } else { $null }
                AnsiEffects     = if ($hasEffect) { $AnsiEffects } else { 0 }
                Label           = $Segment.Label
                ContentFunction = $Segment.RawContent
            }
            $tpl = [PlumeTemplate]::new($stub)
            $rebuilt = $tpl.ResolveAnsiContext()
            $Segment.AnsiFormat = $rebuilt
        }
        if ($PSBoundParameters.ContainsKey('AnsiFormat')) {
            $Segment.AnsiFormat = $AnsiFormat
        }
    }
}
