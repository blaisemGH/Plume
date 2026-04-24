<#
.SYNOPSIS
Add a segment to the prompt line.

.DESCRIPTION
The classic, low-level entry point for registering a prompt segment. Most users should prefer
Add-PlumePreset (for built-in segments) or Register-PlumeSegment (for module authors).

.EXAMPLE
Add-PlumeTemplateItem -ContentFunction { (Get-Date).ToString('HH:mm:ss') } -ForegroundColor Cyan
#>
function Add-PlumeTemplateItem {
    [CmdletBinding()]
    param(
        # The scriptblock that calculates the segment's contents. Receives the resolved ANSI prefix as $args[0].
        [Parameter(Mandatory)]
        [scriptblock]$ContentFunction,

        # Align left or right on the prompt line. Right-aligned items force a multi-line prompt.
        [PlumeAlignment]$Alignment = 'Left',

        # Foreground color. Accepts a [Drawing.KnownColor] name, '#RRGGBB', or 'r;g;b'.
        [ArgumentCompleter({
            param($commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters)
            [Drawing.KnownColor].GetEnumNames() | Where-Object { $_ -like "$wordToComplete*" }
        })]
        [ValidateScript({
            $_ -in [Drawing.KnownColor].GetEnumNames() -or
            $_ -match '^#[A-Fa-f0-9]{6}$' -or
            $_ -match '^((1?[0-9]{1,2}|2[0-5]{2});){2}(1?[0-9]{1,2}|2[0-5]{2})$'
        })]
        [object]$ForegroundColor,

        # Background color. Same format options as ForegroundColor.
        [ArgumentCompleter({
            param($commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters)
            [Drawing.KnownColor].GetEnumNames() | Where-Object { $_ -like "$wordToComplete*" }
        })]
        [ValidateScript({
            $_ -in [Drawing.KnownColor].GetEnumNames() -or
            $_ -match '^#[A-Fa-f0-9]{6}$' -or
            $_ -match '^((1?[0-9]{1,2}|2[0-5]{2});){2}(1?[0-9]{1,2}|2[0-5]{2})$'
        })]
        [object]$BackgroundColor,

        # Divider string between this item and its predecessor.
        [string]$ItemSeparator,

        # ANSI text effects (bold, italicize, underline, etc).
        [AnsiEffectsFlags]$AnsiEffects,

        # Compute ContentFunction once at registration and reuse the value (good for static text like PSVersion).
        [switch]$DoNotRecalculateContentValue,

        # Group identifier. Items with the same group are wrapped together with markers.
        [string]$Group = '0',

        # Force the position. Otherwise items are appended in registration order.
        [int]$ItemPosition,

        # Which line of a multi-line prompt to render on (default 1).
        [int]$LineToPrintOn = 1,

        # Stable identifier for cross-module discovery (Get-PlumeSegment / Update-PlumeSegment).
        [string]$Label,

        # Skip group-marker logic for this item.
        [switch]$NoGroup,

        # Hide this segment when ContentFunction returns empty/null (default $true).
        [bool]$HideIfEmpty = $true,

        # Module that owns this segment. Set automatically by Register-PlumeSegment.
        [string]$Owner,

        # Cache key for memoized rendering. When combined with CacheTtlSeconds > 0, the segment's
        # output is cached for that many seconds. Choose a key that captures the relevant state.
        # May be a literal string OR a scriptblock that returns the key (evaluated per render),
        # which lets you key on dynamic state like { "git-branch:$PWD" }.
        [object]$CacheKey,

        # TTL for the cache entry in seconds. Set with CacheKey.
        [int]$CacheTtlSeconds = 0
    )
    [PlumeConfig]::AddTemplate($PSBoundParameters)
}
