using namespace System.Collections.Generic
using namespace System.Collections.Specialized
using namespace System.Drawing
using namespace System.Text

<#
.SYNOPSIS
Plume class hierarchy.

.DESCRIPTION
There are four classes in this file:
  * Plume          - runtime prompt object that GetPrompt() reads on every prompt.
  * PlumeItem      - DTO consumed by Add-PlumeTemplateItem and the preset system.
  * PlumeConfig    - static state container (left/right segment dictionaries, multiline connectors, etc).
  * PlumeTemplate  - preprocessor that lifts a PlumeItem into a Plume and registers it.

Flow:
  1. User submits a config via Add-PlumeTemplateItem / Register-PlumeSegment / Add-PlumePreset
     (or directly via [PlumeConfig]::AddTemplate()).
  2. PlumeTemplate's constructor copies hashtable entries onto a PlumeItem.
  3. PlumeTemplate.GetTemplate() resolves ANSI, content scriptblock, group/position, and boundaries
     into a finalized Plume object.
  4. The Plume is stored in PlumeConfig::PromptConfigsLeft or ::PromptConfigsRight.
  5. Each prompt cycle, PowerShell calls the global `prompt` function, which calls [Plume]::GetPrompt().
#>

class Plume {
    static [regex]$RegexAnsiReset = [regex]::new("`e\[0m", 'Compiled')
    static [regex]$RegexAllAnsi = [regex]::new("`e[^m]+m", 'Compiled')
    static [regex]$RegexBgRgb = [regex]::new('\[(?:[0-9]+;)*48;2;([0-9]+);([0-9]+);([0-9]+)m', 'Compiled')

    [int]$GroupID = 0
    [int]$LineToPrintOn = 1
    [string]$AnsiFormat
    [string]$BeginningText
    [object]$RawContent
    [scriptblock]$Content
    [string]$EndingText
    [string]$PlaceholderBeginningText
    [string]$PlaceholderEndingText
    [string]$ItemSeparator
    [int]$ItemPosition
    [string]$Label
    [string]$Owner
    [bool]$HideIfEmpty = $true
    # CacheKey may be a literal string OR a scriptblock that returns a string. Scriptblock form
    # is evaluated per-render so segments can key on dynamic state like $PWD or $env:KUBECONFIG.
    [object]$CacheKey
    [int]$CacheTtlSeconds = 0
    [string]$UniqueId = ([Guid]::NewGuid().Guid)

    static [string] GetPrompt() {
        $ansiReset = "`e[0m"
        $setLastLine = [PlumeConfig]::MultiLineConnector + [PlumeConfig]::MultiLineConnectorOpenLastLine

        $leftItems = [PlumeConfig]::PromptConfigsLeft
        $rightItems = [PlumeConfig]::PromptConfigsRight

        $itemLines = @($leftItems.Values.LineToPrintOn) + @($rightItems.Values.LineToPrintOn) |
            Sort-Object -Unique
        if (-not $itemLines) { $itemLines = @(1) }
        $minItemLine = $itemLines[0]
        $maxItemLine = $itemLines[-1]

        # Build each line.
        $renderedLines = [List[string]]::new()

        foreach ($line in $itemLines) {
            $leftPrompt = [Plume]::ComposeSidePrompt($leftItems, $line, $ansiReset, $true)
            $rightPrompt = [Plume]::ComposeSidePrompt($rightItems, $line, $ansiReset, $false)

            $isFirst = ($line -eq $minItemLine)
            $isLast = ($line -eq $maxItemLine)
            $lineConnector = [Plume]::ResolveLineConnector($isFirst, $isLast, [bool]$rightPrompt)
            if ($isLast -and -not [PlumeConfig]::NoItemsOnLastLine -and -not $rightPrompt) {
                # OpenLastLine has been consumed by ResolveLineConnector for this case.
                $setLastLine = $null
            }

            $promptLine = [Plume]::ComposeSingleLine($leftPrompt, $rightPrompt, $ansiReset)
            $renderedLines.Add($lineConnector + $promptLine)
        }

        # Filter out lines that are pure middle-connectors (no real content) - matches 1.0.3 behavior.
        $middleConnector = [PlumeConfig]::MultiLineConnectorOpenMiddleLine
        if ($middleConnector) {
            $filtered = foreach ($candidate in $renderedLines) {
                if (($candidate -replace [regex]::Escape($middleConnector))) { $candidate }
            }
            $renderedLines = [List[string]]::new()
            foreach ($f in $filtered) { $renderedLines.Add($f) }
        }

        return (
            [Environment]::NewLine * [PlumeConfig]::EmptyLinesToPrecedePromptline +
            ($renderedLines -join [PlumeConfig]::MultiLineConnector) +
            $setLastLine +
            [PlumeConfig]::DefaultPromptBeckon
        )
    }

    # Composes one side (left or right) of a single prompt line.
    # $isLeftSide controls whether HideIfEmpty applies (it now applies symmetrically; left used to be implicit).
    static hidden [string] ComposeSidePrompt(
        [SortedDictionary[int,Plume]]$items,
        [int]$line,
        [string]$ansiReset,
        [bool]$isLeftSide
    ) {
        $parts = foreach ($kv in $items.GetEnumerator()) {
            $item = $kv.Value
            if ($item.LineToPrintOn -ne $line) { continue }

            $body = [Plume]::InvokeItemContent($item, $ansiReset)

            if (-not $body -and $item.HideIfEmpty) { continue }

            $ansiReset + $item.BeginningText + $item.AnsiFormat + $body + $item.EndingText + $ansiReset
        }
        $combined = ($parts -join '')
        if (-not $isLeftSide) {
            # Right-side cleanup: collapse trailing redundant resets.
            $combined = $combined -replace "($([Plume]::RegexAnsiReset)\s*)*(?=$([Plume]::RegexAnsiReset)$)"
        }
        return $combined
    }

    # Invokes the segment's content scriptblock, honoring the cache primitive when configured.
    # Failures are swallowed to Write-Debug so a broken segment never breaks the prompt.
    static hidden [string] InvokeItemContent([Plume]$item, [string]$ansiReset) {
        try {
            $ansiArg = $ansiReset + $item.AnsiFormat
            if ($item.CacheKey -and $item.CacheTtlSeconds -gt 0) {
                $resolvedKey = if ($item.CacheKey -is [scriptblock]) {
                    [string](& $item.CacheKey)
                } else {
                    [string]$item.CacheKey
                }
                if ($resolvedKey) {
                    $script = $item.Content
                    $factory = { (& $script $ansiArg) -join '' }.GetNewClosure()
                    return [string][PlumeCache]::Get($resolvedKey, $item.CacheTtlSeconds, $factory)
                }
            }
            return ((& $item.Content $ansiArg) -join '')
        } catch {
            Write-Debug "Plume segment '$($item.Label)' failed: $_"
            return ''
        }
    }

    static hidden [string] ResolveLineConnector([bool]$isFirst, [bool]$isLast, [bool]$hasRight) {
        if ($isFirst) {
            return [PlumeConfig]::MultiLineConnectorOpenFirstLine
        }
        if ($isLast -and -not [PlumeConfig]::NoItemsOnLastLine -and -not $hasRight) {
            return [PlumeConfig]::MultiLineConnectorOpenLastLine
        }
        return [PlumeConfig]::MultiLineConnectorOpenMiddleLine
    }

    # Joins left + right with appropriate spacing or wraps if the line overflows.
    static hidden [string] ComposeSingleLine([string]$leftPrompt, [string]$rightPrompt, [string]$ansiReset) {
        if (-not $rightPrompt.Length) {
            return $leftPrompt
        }

        $consoleWidth = [Plume]::TryGetConsoleWidth()
        $leftWidth = ($leftPrompt -replace [Plume]::RegexAllAnsi).Length
        $rightWidth = ($rightPrompt -replace [Plume]::RegexAllAnsi).Length
        $middle = $consoleWidth - $leftWidth - $rightWidth

        if ($middle -gt 0) {
            return $leftPrompt + (' ' * $middle) + $rightPrompt
        }

        return [Plume]::WrapOverflowLine($leftPrompt, $rightPrompt, $ansiReset, $consoleWidth, $rightWidth)
    }

    static hidden [int] TryGetConsoleWidth() {
        try {
            $w = [Console]::WindowWidth
            if ($w -gt 0) { return $w }
        } catch {}
        return 120
    }

    # Splits an over-long left prompt across multiple physical lines, preserving ANSI state.
    static hidden [string] WrapOverflowLine(
        [string]$leftPrompt,
        [string]$rightPrompt,
        [string]$ansiReset,
        [int]$consoleWidth,
        [int]$rightWidth
    ) {
        $lineOpener = if ([PlumeConfig]::MultiLineConnectorOpenMiddleLine) {
            [PlumeConfig]::MultiLineConnectorOpenMiddleLine + ' '
        } else { '' }

        $widthPerWrappedLine = $consoleWidth - $lineOpener.Length
        if ($widthPerWrappedLine -lt 1) { $widthPerWrappedLine = $consoleWidth }

        $sb = [StringBuilder]::new()
        $inAnsi = $false
        $currentAnsiString = ''
        $visibleCount = 0
        $isFirstLine = $true

        foreach ($char in $leftPrompt.ToCharArray()) {
            if ($char -eq "`e") {
                $inAnsi = $true
                $currentAnsiString = [string]$char
            } elseif ($inAnsi) {
                $currentAnsiString += $char
                if ($char -eq 'm') {
                    $inAnsi = $false
                }
            } else {
                $visibleCount++
            }

            $widthThisLine = if ($isFirstLine) { $consoleWidth } else { $widthPerWrappedLine }

            [void]$sb.Append($char)

            if (-not $inAnsi -and $visibleCount -gt 0 -and ($visibleCount % $widthThisLine) -eq 0) {
                [void]$sb.Append($ansiReset)
                [void]$sb.Append([Environment]::NewLine)
                [void]$sb.Append($lineOpener)
                [void]$sb.Append($currentAnsiString)
                $isFirstLine = $false
                $visibleCount = 0
            }
        }

        $padding = $widthPerWrappedLine - $rightWidth
        if ($padding -lt 0) { $padding = 0 }

        return (
            $sb.ToString() + $ansiReset +
            [Environment]::NewLine +
            $lineOpener +
            (' ' * $padding) +
            $rightPrompt
        )
    }
}

<#
DTO representing a user-facing segment configuration. Inherits from Plume to preserve the
backdoor option of injecting a runtime Plume object directly via AddTemplate().
#>
class PlumeItem : Plume {
    [PlumeAlignment]$Alignment
    [object]$ForegroundColor
    [object]$BackgroundColor
    [AnsiEffectsFlags]$AnsiEffects
    [scriptblock]$ContentFunction
    [bool]$DoNotRecalculateContentValue
    [string]$Group
    [bool]$NoGroup
}

<#
Static state container. All "global" prompt configuration lives here so the prompt function can
read it without touching session-scoped variables.
#>
class PlumeConfig {
    static [SortedDictionary[int,Plume]]$PromptConfigsLeft = [SortedDictionary[int,Plume]]::new()
    static [SortedDictionary[int,Plume]]$PromptConfigsRight = [SortedDictionary[int,Plume]]::new()
    static [string]$MultiLineConnector
    static [string]$MultiLineConnectorOpenFirstLine
    static [string]$MultiLineConnectorOpenMiddleLine
    static [string]$MultiLineConnectorOpenLastLine
    static [hashtable]$MultiLineConnectorOpenDefaults = @{
        FirstLine = [string][char]0x250C    # ┌
        MiddleLine = [string][char]0x2502   # │
        LastLine = [string][char]0x2514     # └
    }
    static [bool]$NoItemsOnLastLine
    static [string]$DefaultPromptBeckon = '> '
    static [int]$EmptyLinesToPrecedePromptline = 0
    static [int]$SpacesBetweenItemSeparators = 0
    # Default to a black-ish background so ColorRGB.TryParseString resolves cleanly. Users can
    # override via Set-PlumeConfig -TerminalBackgroundColor.
    static [string]$TerminalBackgroundColor = '0;0;0'
    static [OrderedDictionary]$GroupMarkerMaps = [ordered]@{ 0 = @{
        open = ''
        close = ''
    }}
    # -1 sentinels disable default group markers; setting to 0 (via UseDefaultGroupMarkers) enables.
    static [int]$DefaultGroupIDLeft = -1
    static [int]$DefaultGroupIDRight = -1
    static [OrderedDictionary]$MapGroupIDToNames = [ordered]@{0 = '0'}

    static [void] AddTemplate ([hashtable]$configToAdd) {
        $alignment = if ($configToAdd.Alignment -eq 'Right') { 'Right' } else { 'Left' }

        if ($alignment -eq 'Right') {
            if (-not [PlumeConfig]::MultiLineConnector) {
                [PlumeConfig]::SetMultilineConnector()
            }
            $alignedConfigDict = [PlumeConfig]::PromptConfigsRight
        } else {
            $alignedConfigDict = [PlumeConfig]::PromptConfigsLeft
        }

        if ([PlumeConfig]::IsDuplicate($alignedConfigDict, $configToAdd)) {
            return
        }

        [PlumeConfig]::RemoveDefaultTemplate($alignedConfigDict)

        $template = [PlumeTemplate]::new($configToAdd)
        $finalized = $template.GetTemplate($alignedConfigDict)
        $itemPosition = $template.GetItemPosition($alignedConfigDict)
        $alignedConfigDict[$itemPosition] = $finalized

        if ([PlumeConfig]::"DefaultGroupID$alignment" -ge 0 -and -not $configToAdd.NoGroup) {
            $template.SetGroupMarkers($alignedConfigDict, [Math]::Max(1, [int]$configToAdd.LineToPrintOn))
        } else {
            # Strip the leading separator on the very first item of the line.
            $alignedConfigDict.GetEnumerator() |
                Where-Object {$_.Value.LineToPrintOn -eq [int]$configToAdd.LineToPrintOn} |
                Select-Object -ExpandProperty Key -First 1 | ForEach-Object {
                    $alignedConfigDict[$_].BeginningText = ''
                }
        }
    }

    # Backdoor: inject a fully-constructed Plume without preprocessing.
    static [void] AddTemplate ([Plume]$promptItem, [int]$id, [PlumeAlignment]$alignment) {
        [PlumeConfig]::RemoveDefaultTemplate()
        if ($alignment -eq [PlumeAlignment]::Right) {
            [PlumeConfig]::PromptConfigsRight[$id] = $promptItem
        } else {
            [PlumeConfig]::PromptConfigsLeft[$id] = $promptItem
        }
    }

    static hidden [bool] IsDuplicate(
        [SortedDictionary[int,Plume]]$alignedConfigDict,
        [hashtable]$configToAdd
    ) {
        if (-not $alignedConfigDict.Count) { return $false }
        $candidateBody = if ($configToAdd.ContentFunction) { $configToAdd.ContentFunction.ToString() } else { $null }
        $candidateUid = $configToAdd.UniqueId
        foreach ($existing in $alignedConfigDict.Values) {
            if ($candidateUid -and $existing.UniqueId -eq $candidateUid) { return $true }
            if ($candidateBody -and $existing.RawContent -and $existing.RawContent.ToString() -eq $candidateBody) { return $true }
        }
        return $false
    }

    static [void] RemoveDefaultTemplate() {
        [PlumeConfig]::RemoveDefaultTemplate([PlumeConfig]::PromptConfigsLeft)
        [PlumeConfig]::RemoveDefaultTemplate([PlumeConfig]::PromptConfigsRight)
    }
    static [void] RemoveDefaultTemplate([SortedDictionary[int,Plume]]$promptConfig) {
        $keysToRemove = @($promptConfig.Keys | Where-Object { [int]$_ -lt 1 })
        foreach ($key in $keysToRemove) {
            [void]$promptConfig.Remove($key)
        }
    }

    # Reset all dynamic state. Used by tests and by Reset-PlumeConfig.
    static [void] Reset() {
        [PlumeConfig]::PromptConfigsLeft = [SortedDictionary[int,Plume]]::new()
        [PlumeConfig]::PromptConfigsRight = [SortedDictionary[int,Plume]]::new()
        [PlumeConfig]::MultiLineConnector = $null
        [PlumeConfig]::MultiLineConnectorOpenFirstLine = $null
        [PlumeConfig]::MultiLineConnectorOpenMiddleLine = $null
        [PlumeConfig]::MultiLineConnectorOpenLastLine = $null
        [PlumeConfig]::NoItemsOnLastLine = $false
        [PlumeConfig]::DefaultPromptBeckon = '> '
        [PlumeConfig]::EmptyLinesToPrecedePromptline = 0
        [PlumeConfig]::SpacesBetweenItemSeparators = 0
        [PlumeConfig]::TerminalBackgroundColor = '0;0;0'
        [PlumeConfig]::DefaultGroupIDLeft = -1
        [PlumeConfig]::DefaultGroupIDRight = -1
        [PlumeConfig]::GroupMarkerMaps = [ordered]@{ 0 = @{ open = ''; close = '' } }
        [PlumeConfig]::MapGroupIDToNames = [ordered]@{ 0 = '0' }
    }

    static [void] UseDefaultGroupMarkers([PlumeAlignment]$alignment) {
        if ($alignment -eq [PlumeAlignment]::Right) {
            [PlumeConfig]::DefaultGroupIDRight = 0
        } else {
            [PlumeConfig]::DefaultGroupIDLeft = 0
        }
    }

    static [void] SetDefaultGroupMarkers([PlumeAlignment]$alignment, [Hashtable]$markerSet) {
        [PlumeConfig]::UseDefaultGroupMarkers($alignment)
        [PlumeConfig]::GroupMarkerMaps[0] = $markerSet
    }

    static [int] ResolveGroupId([string]$groupID) {
        if ($groupID -as [int]) {
            return [int]$groupID
        }
        $existingId = [PlumeConfig]::MapGroupIDToNames.GetEnumerator() |
            Where-Object { $_.Value -eq $groupID } |
            Select-Object -ExpandProperty Key -First 1
        if ($null -ne $existingId) { return [int]$existingId }

        $latestKey = @([PlumeConfig]::MapGroupIDToNames.Keys)[-1]
        $newKey = [int]$latestKey + 1
        [PlumeConfig]::MapGroupIDToNames.Add($newKey, $groupID)
        return $newKey
    }

    static [void] AddGroupMarkerMap([string]$id, [string]$openMarker, [string]$closeMarker) {
        $groupId = [PlumeConfig]::ResolveGroupId($id)
        [PlumeConfig]::GroupMarkerMaps[$groupId] = @{
            open = $openMarker
            close = $closeMarker
        }
    }

    # Single-arg overload: mirror the default group's markers onto the new id.
    static [void] AddGroupMarkerMap([string]$id) {
        $groupId = [PlumeConfig]::ResolveGroupId($id)
        $defaultMap = [PlumeConfig]::GroupMarkerMaps[0]
        if (-not $defaultMap) {
            $defaultMap = @{ open = ''; close = '' }
        }
        [PlumeConfig]::GroupMarkerMaps[$groupId] = $defaultMap
    }

    static [void] SetMultilineConnector() {
        [PlumeConfig]::MultiLineConnector = [Environment]::NewLine
        [PlumeConfig]::MultiLineConnectorOpenFirstLine = [PlumeConfig]::MultiLineConnectorOpenDefaults.FirstLine
        [PlumeConfig]::MultiLineConnectorOpenMiddleLine = [PlumeConfig]::MultiLineConnectorOpenDefaults.MiddleLine
        [PlumeConfig]::MultiLineConnectorOpenLastLine = [PlumeConfig]::MultiLineConnectorOpenDefaults.LastLine
    }

    static [void] SetMultilineConnector([string]$open, [string]$middle, [string]$close) {
        [PlumeConfig]::MultiLineConnector = [Environment]::NewLine
        [PlumeConfig]::MultiLineConnectorOpenFirstLine = $open
        [PlumeConfig]::MultiLineConnectorOpenMiddleLine = $middle
        [PlumeConfig]::MultiLineConnectorOpenLastLine = $close
    }

    static [void] SetSpaceBetweenItemSeparators([int]$numberOfSpaces, [string]$terminalBackgroundColor) {
        if ($numberOfSpaces -lt 0) {
            throw "SpacesBetweenItemSeparators must be >= 0; got $numberOfSpaces"
        }
        [PlumeConfig]::SpacesBetweenItemSeparators = $numberOfSpaces
        if ($terminalBackgroundColor) {
            [PlumeConfig]::TerminalBackgroundColor = $terminalBackgroundColor
        }
    }

    # Find a registered segment by its Label (case-insensitive). Returns $null if not found.
    static [Plume] FindSegmentByLabel([string]$label) {
        foreach ($side in @([PlumeConfig]::PromptConfigsLeft, [PlumeConfig]::PromptConfigsRight)) {
            foreach ($entry in $side.Values) {
                if ($entry.Label -and $entry.Label -ieq $label) {
                    return $entry
                }
            }
        }
        return $null
    }
}

<#
Refines a PlumeItem into a finalized Plume. This class exists only for the duration of one
AddTemplate call.
#>
class PlumeTemplate {
    [PlumeItem]$config = [PlumeItem]::new()
    [int]$ItemPosition

    PlumeTemplate([hashtable]$configToAdd) {
        foreach ($entry in $configToAdd.GetEnumerator()) {
            try {
                $this.config.($entry.Key) = $entry.Value
            } catch {
                Write-Warning ("Plume: unrecognized config property '{0}' (value: {1}). " +
                    "Allowed properties: {2}" -f
                    $entry.Key,
                    $entry.Value,
                    (([PlumeItem]::new() | Get-Member -MemberType Properties).Name -join ', '))
                Write-Debug $_.Exception.ToString()
            }
        }
    }

    [int] GetItemPosition([SortedDictionary[int,Plume]]$promptConfig) {
        if ($this.ItemPosition) {
            if ($promptConfig.ContainsKey($this.ItemPosition)) {
                $this.InsertItemPosition($promptConfig)
            }
            return $this.ItemPosition
        }
        if ($promptConfig.Count -eq 0) { return 1 }
        return ([int](@($promptConfig.Keys)[-1]) + 1)
    }

    # Shifts existing entries up by one to make room for an explicit ItemPosition.
    [void] InsertItemPosition([SortedDictionary[int,Plume]]$promptConfig) {
        $laterKeys = @($promptConfig.Keys | Where-Object { [int]$_ -ge $this.ItemPosition } | Sort-Object -Descending)
        foreach ($key in $laterKeys) {
            $promptConfig[($key + 1)] = $promptConfig[$key]
            [void]$promptConfig.Remove($key)
        }
    }

    [void] SetGroupMarkers([SortedDictionary[int,Plume]]$promptConfig, [int]$LineToPrintOn) {
        $itemsOnLine = @($promptConfig.Values | Where-Object { $_.LineToPrintOn -eq $LineToPrintOn })
        if (-not $itemsOnLine) { return }

        $groupIds = @($itemsOnLine | ForEach-Object GroupID | Sort-Object -Unique)
        foreach ($groupID in $groupIds) {
            if (-not [PlumeConfig]::GroupMarkerMaps[[int]$groupID]) {
                [PlumeConfig]::AddGroupMarkerMap([string]$groupID)
            }

            $matchingKeys = @($promptConfig.Keys | Where-Object {
                $promptConfig[$_].GroupID -eq $groupID -and $promptConfig[$_].LineToPrintOn -eq $LineToPrintOn
            })
            if (-not $matchingKeys) { continue }
            $keyOfFirstItemInGroup = $matchingKeys[0]
            $keyOfLastItemInGroup = $matchingKeys[-1]

            $this.RemoveExistingGroupMarkers($promptConfig, $keyOfFirstItemInGroup, $keyOfLastItemInGroup, $groupID)
            $this.SetOpenGroupMarker($promptConfig, $keyOfFirstItemInGroup, $groupID)
            $this.SetCloseGroupMarker($promptConfig, $keyOfLastItemInGroup, $groupID)
        }
    }

    [void] RemoveExistingGroupMarkers([SortedDictionary[int,Plume]]$promptConfig, [int]$keyFirstItem, [int]$keyLastItem, [int]$groupID) {
        $groupMap = [PlumeConfig]::GroupMarkerMaps.$groupID
        if (-not $groupMap) { return }
        $groupOpenMarker = $groupMap.open
        $groupCloseMarker = $groupMap.close
        foreach ($key in $keyFirstItem..$keyLastItem) {
            if (-not $promptConfig.ContainsKey($key)) { continue }
            if (($promptConfig[$key].BeginningText -replace "`e\[[^m]+m") -eq $groupOpenMarker) {
                $promptConfig[$key].BeginningText = $promptConfig[$key].PlaceholderBeginningText
            }
            if (($promptConfig[$key].EndingText -replace "`e\[[^m]+m") -eq $groupCloseMarker) {
                $promptConfig[$key].EndingText = $promptConfig[$key].PlaceholderEndingText
            }
        }
    }

    [void] SetOpenGroupMarker([SortedDictionary[int,Plume]]$promptConfig, [int]$keyFirstItem, [int]$groupID) {
        $itemBGColor = $this.GetBackgroundColorAnsi($promptConfig[$keyFirstItem].AnsiFormat)
        $markerFGColor = $this.FormatColorAsAnsi($itemBGColor, $false)
        $promptConfig[$keyFirstItem].BeginningText = "`e[0m" + $markerFGColor + [PlumeConfig]::GroupMarkerMaps[$groupID].open + "`e[0m"
    }

    [void] SetCloseGroupMarker([SortedDictionary[int,Plume]]$promptConfig, [int]$keyLastItem, [int]$groupID) {
        $itemBGColor = $this.GetBackgroundColorAnsi($promptConfig[$keyLastItem].AnsiFormat)
        $markerFGColor = $this.FormatColorAsAnsi($itemBGColor, $false)
        $promptConfig[$keyLastItem].EndingText = "`e[0m" + $markerFGColor + [PlumeConfig]::GroupMarkerMaps[$groupID].close + "`e[0m"

        $keyPenultimateItem = $keyLastItem - 1
        $lastItemSeparator = $promptConfig[$keyLastItem].ItemSeparator
        if ($keyPenultimateItem -gt 0 -and $promptConfig.ContainsKey($keyPenultimateItem)) {
            $penultimateItemSeparator = $promptConfig[$keyPenultimateItem].ItemSeparator
            if ($lastItemSeparator -and $penultimateItemSeparator) {
                $promptConfig[$keyPenultimateItem].EndingText = $promptConfig[$keyPenultimateItem].EndingText -replace $penultimateItemSeparator, $lastItemSeparator
            }
        }
    }

    [Plume] GetTemplate([SortedDictionary[int,Plume]]$allConfigs) {
        $ansiFormat = $this.ResolveAnsiContext()
        $content = $this.ResolveContent()
        $groupID = $this.ResolveGroup()
        $this.ItemPosition = $this.ResolvePosition($allConfigs, $groupID)
        $boundaries = $this.ResolveItemBoundaries($allConfigs)

        return [Plume]@{
            LineToPrintOn = $this.config.LineToPrintOn
            GroupID = $groupID
            AnsiFormat = $ansiFormat
            BeginningText = $boundaries.Beginning
            RawContent = $this.config.ContentFunction
            Content = $content
            EndingText = $boundaries.Ending
            PlaceholderBeginningText = $boundaries.Beginning
            PlaceholderEndingText = $boundaries.Ending
            ItemSeparator = $this.config.ItemSeparator
            Label = $this.config.Label
            Owner = $this.config.Owner
            HideIfEmpty = $this.config.HideIfEmpty
            CacheKey = $this.config.CacheKey
            CacheTtlSeconds = $this.config.CacheTtlSeconds
        }
    }

    [string] ResolveAnsiContext() {
        if ($this.config.AnsiFormat) {
            return $this.config.AnsiFormat
        }
        $ansiEffects = if ($this.config.AnsiEffects) { $this.ResolveAnsiEffects($this.config.AnsiEffects) } else { '' }
        $fgColor = if ($this.config.ForegroundColor) { $this.FormatColorAsAnsi($this.config.ForegroundColor, $false) } else { '' }
        $bgColor = if ($this.config.BackgroundColor) { $this.FormatColorAsAnsi($this.config.BackgroundColor, $true) } else { '' }
        return $fgColor + $bgColor + $ansiEffects
    }

    [scriptblock] ResolveContent() {
        $contentFunction = switch ($this.config.ContentFunction) {
            { $_ -is [scriptblock] }    { $this.config.ContentFunction; break }
            { $_ -is [string] }         { [scriptblock]::Create($this.config.ContentFunction); break }
            default                     { { $this.config.ContentFunction } }
        }
        if ($this.config.Content) {
            return $this.config.Content
        }
        if ($this.config.DoNotRecalculateContentValue) {
            [string]$staticOutput = & $contentFunction
            return { $staticOutput }.GetNewClosure()
        }
        return $contentFunction
    }

    [int] ResolveGroup() {
        if ($this.config.GroupID) {
            return [int]$this.config.GroupID
        }
        if ($this.config.Group) {
            return [PlumeConfig]::ResolveGroupId($this.config.Group)
        }
        return 0
    }

    [int] ResolvePosition([SortedDictionary[int,Plume]]$allConfigs, [int]$groupID) {
        $allKeys = @($allConfigs.Keys)
        $previousItemKey = if ($allKeys.Count) { $allKeys[-1] } else { $null }
        $allGroupIDs = @($allConfigs.Values.GroupID | Sort-Object -Unique)
        $previousGroupID = if ($previousItemKey) { $allConfigs[$previousItemKey].GroupID } else { $null }

        # If the new item belongs to an existing group but the most recent item is in a different group,
        # splice the new item in next to its group-mates.
        if ($allGroupIDs -contains $groupID -and ($null -eq $previousGroupID -or $previousGroupID -ne $groupID)) {
            $lastGroupItem = $allConfigs.GetEnumerator() |
                Where-Object {
                    $_.Value.GroupID -eq $groupID -and
                    $_.Value.LineToPrintOn -eq $this.config.LineToPrintOn
                } |
                ForEach-Object Key |
                Select-Object -Last 1
            if ($lastGroupItem) { return $lastGroupItem + 1 }
        }
        if ($this.config.ItemPosition) {
            return [int]$this.config.ItemPosition
        }
        if (-not $allKeys.Count) { return 1 }
        return ([int]$allKeys[-1] + 1)
    }

    # Returns @{ Beginning = ..., Ending = ... } for the item's wrapping strings.
    [hashtable] ResolveItemBoundaries([SortedDictionary[int,Plume]]$allConfigs) {
        if ([PlumeConfig]::SpacesBetweenItemSeparators) {
            return $this.ResolveBoundariesSpacedSeparator()
        }
        return $this.ResolveBoundariesAdjacentSeparator($allConfigs)
    }

    hidden [hashtable] ResolveBoundariesSpacedSeparator() {
        $beginning = if ($this.config.BeginningText) {
            $this.config.BeginningText
        } elseif ($this.config.ItemSeparator -and $this.config.BackgroundColor) {
            (' ' * ([PlumeConfig]::SpacesBetweenItemSeparators - 1)) +
            $this.GetFormattedItemSeparator($this.config.ItemSeparator, $this.config.BackgroundColor, $false)
        } elseif ($this.config.ItemSeparator) {
            $this.config.ItemSeparator
        } else { '' }

        $ending = if ($this.config.EndingText) {
            $this.config.EndingText
        } elseif ($this.config.ItemSeparator) {
            $this.GetFormattedItemSeparator($this.config.ItemSeparator, $this.config.BackgroundColor, $true)
        } else { '' }

        return @{ Beginning = $beginning; Ending = $ending }
    }

    hidden [hashtable] ResolveBoundariesAdjacentSeparator([SortedDictionary[int,Plume]]$allConfigs) {
        $allKeys = @($allConfigs.Keys)
        $previousItemKey = if ($allKeys.Count) { $allKeys[-1] } else { $null }

        $beginning = if ($this.config.BeginningText) {
            $this.config.BeginningText
        } elseif ($this.config.ItemSeparator -and $previousItemKey -and $this.config.BackgroundColor) {
            $this.GetFormattedItemSeparator($this.config.ItemSeparator, $this.config.BackgroundColor, $allConfigs[$previousItemKey])
        } elseif ($this.config.ItemSeparator) {
            $this.config.ItemSeparator
        } else { '' }

        $ending = if ($this.config.EndingText) { $this.config.EndingText } else { '' }

        return @{ Beginning = $beginning; Ending = $ending }
    }

    [string] ResolveAnsiEffects([AnsiEffectsFlags]$ansiEffects) {
        $sb = [StringBuilder]::new()
        foreach ($name in [AnsiEffectsFlags].GetEnumNames()) {
            if ($ansiEffects.HasFlag([AnsiEffectsFlags]::$name)) {
                [void]$sb.Append("`e[$([int][AnsiEffects]$name)m")
            }
        }
        return $sb.ToString()
    }

    [string] ResolveAnsiEffects([string]$ansiEffects) {
        return $ansiEffects
    }

    [string] FormatColorAsAnsi([string]$color, [bool]$isBackground) {
        $colorRGB = [ColorRGB]::TryParseString($color)
        if (-not $colorRGB) {
            return $color
        }
        return $colorRGB.ConvertColorRGBToAnsi($isBackground)
    }

    [string] GetFormattedItemSeparator([string]$wrappingString, [string]$bgColor, [bool]$isEndingString) {
        $backgroundColor = ''
        $foregroundColor = ''
        if ($isEndingString) {
            $foregroundColor = $this.FormatColorAsAnsi($bgColor, $false)
        } else {
            $foregroundColor = $this.FormatColorAsAnsi([PlumeConfig]::TerminalBackgroundColor, $false)
            $backgroundColor = $this.FormatColorAsAnsi($bgColor, $true)
        }
        return "`e[0m" + $foregroundColor + $backgroundColor + $wrappingString + "`e[0m"
    }

    [string] GetFormattedItemSeparator([string]$wrappingString, [string]$bgColor, [Plume]$previousItemConfig) {
        $previousBgRgb = $this.GetBackgroundColorAnsi($previousItemConfig.AnsiFormat)
        $foregroundColor = $this.FormatColorAsAnsi($previousBgRgb, $false)
        $backgroundColor = $this.FormatColorAsAnsi($bgColor, $true)
        return "`e[0m" + $foregroundColor + $backgroundColor + $wrappingString + "`e[0m"
    }

    # Extract an "R;G;B" string from any ANSI sequence containing a 24-bit background. Falls back
    # to the configured terminal background. Tolerates the leading "1;" bold flag and bare "48;2;..." forms.
    [string] GetBackgroundColorAnsi([string]$ansiColorString) {
        if (-not $ansiColorString) {
            return [PlumeConfig]::TerminalBackgroundColor
        }
        $match = [Plume]::RegexBgRgb.Match($ansiColorString)
        if ($match.Success) {
            return "$($match.Groups[1].Value);$($match.Groups[2].Value);$($match.Groups[3].Value)"
        }
        return [PlumeConfig]::TerminalBackgroundColor
    }
}
