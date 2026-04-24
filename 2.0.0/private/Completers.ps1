using namespace System.Collections
using namespace System.Collections.Generic
using namespace System.Drawing
using namespace System.Management.Automation
using namespace System.Management.Automation.Language

<#
.SYNOPSIS
ArgumentCompleter classes for Plume.

.DESCRIPTION
Each class implements [IArgumentCompleter] and is referenced by [ArgumentCompleter([...])]
attributes on public function parameters. Class form is preferred over inline scriptblocks for
two reasons:
  1. The same class can be referenced from multiple parameters/files without duplication.
  2. Module state (e.g. registered segments, cache keys) is read at completion time, not at
     module-import time, so completions are always current without import-time side effects.

The class implementations live here in private/ because consumers should never instantiate them
directly; they're invoked by PowerShell's argument-completion engine.
#>

class PlumeColorCompleter : IArgumentCompleter {
    # Static list of the canonical color names users can pass to -ForegroundColor / -BackgroundColor.
    # Built once on first use, then cached.
    static hidden [string[]]$CachedColorNames = $null

    static hidden [string[]] GetColorNames() {
        if ($null -eq [PlumeColorCompleter]::CachedColorNames) {
            [PlumeColorCompleter]::CachedColorNames = @(
                [enum]::GetNames([System.Drawing.KnownColor])
            ) | Sort-Object
        }
        return [PlumeColorCompleter]::CachedColorNames
    }

    [IEnumerable[CompletionResult]] CompleteArgument(
        [string]$commandName,
        [string]$parameterName,
        [string]$wordToComplete,
        [CommandAst]$commandAst,
        [IDictionary]$fakeBoundParameters
    ) {
        $results = [List[CompletionResult]]::new()
        $bare = $wordToComplete.Trim("'", '"')
        foreach ($name in [PlumeColorCompleter]::GetColorNames()) {
            if ($name -like "$bare*") {
                # Quote names containing spaces (none of the KnownColors do, but defensive).
                $completion = if ($name -match '\s') { "'$name'" } else { $name }
                $results.Add([CompletionResult]::new($completion, $name, 'ParameterValue', $name))
            }
        }
        return $results
    }
}

class PlumePresetNameCompleter : IArgumentCompleter {
    [IEnumerable[CompletionResult]] CompleteArgument(
        [string]$commandName,
        [string]$parameterName,
        [string]$wordToComplete,
        [CommandAst]$commandAst,
        [IDictionary]$fakeBoundParameters
    ) {
        $results = [List[CompletionResult]]::new()
        # The preset registry lives in module script scope. SessionState lookup keeps the class
        # out of the import-time-side-effect category.
        $names = $null
        try {
            $names = (Get-Variable -Name PlumePresetNames -Scope Script -ErrorAction Stop).Value
        } catch {
            return $results
        }
        $bare = $wordToComplete.Trim("'", '"')
        foreach ($name in ($names | Sort-Object)) {
            if ($name -like "$bare*") {
                $results.Add([CompletionResult]::new($name, $name, 'ParameterValue', "Preset $name"))
            }
        }
        return $results
    }
}

class PlumeOwnerCompleter : IArgumentCompleter {
    [IEnumerable[CompletionResult]] CompleteArgument(
        [string]$commandName,
        [string]$parameterName,
        [string]$wordToComplete,
        [CommandAst]$commandAst,
        [IDictionary]$fakeBoundParameters
    ) {
        $results = [List[CompletionResult]]::new()
        try {
            $owners = @(
                [PlumeConfig]::PromptConfigsLeft.Values.Owner
                [PlumeConfig]::PromptConfigsRight.Values.Owner
            ) | Where-Object { $_ } | Sort-Object -Unique
        } catch { return $results }

        $bare = $wordToComplete.Trim("'", '"')
        foreach ($owner in $owners) {
            if ($owner -like "$bare*") {
                $results.Add([CompletionResult]::new($owner, $owner, 'ParameterValue', "Owner $owner"))
            }
        }
        return $results
    }
}

class PlumeLabelCompleter : IArgumentCompleter {
    [IEnumerable[CompletionResult]] CompleteArgument(
        [string]$commandName,
        [string]$parameterName,
        [string]$wordToComplete,
        [CommandAst]$commandAst,
        [IDictionary]$fakeBoundParameters
    ) {
        $results = [List[CompletionResult]]::new()
        $boundOwner = $null
        if ($fakeBoundParameters -and $fakeBoundParameters.Contains('Owner')) {
            $boundOwner = [string]$fakeBoundParameters['Owner']
        }

        try {
            $segments = @(
                [PlumeConfig]::PromptConfigsLeft.Values
                [PlumeConfig]::PromptConfigsRight.Values
            )
        } catch { return $results }

        $bare = $wordToComplete.Trim("'", '"')
        $candidates = foreach ($s in $segments) {
            if (-not $s.Label) { continue }
            if ($boundOwner) {
                # Owner is bound: filter to segments owned by it and emit unqualified labels.
                if ($s.Owner -ieq $boundOwner) {
                    # If full label is "Owner.Short", strip the "Owner." prefix for display.
                    $short = if ($s.Label -like "$($s.Owner).*") {
                        $s.Label.Substring($s.Owner.Length + 1)
                    } else { $s.Label }
                    [pscustomobject]@{ Display = $short; Tooltip = $s.Label }
                }
            } else {
                # Owner not bound: emit fully-qualified labels.
                [pscustomobject]@{ Display = $s.Label; Tooltip = $s.Label }
            }
        }
        $candidates = $candidates | Sort-Object Display -Unique
        foreach ($c in $candidates) {
            if ($c.Display -like "$bare*") {
                $completion = if ($c.Display -match '\s') { "'$($c.Display)'" } else { $c.Display }
                $results.Add([CompletionResult]::new($completion, $c.Display, 'ParameterValue', $c.Tooltip))
            }
        }
        return $results
    }
}

class PlumeCacheKeyCompleter : IArgumentCompleter {
    [IEnumerable[CompletionResult]] CompleteArgument(
        [string]$commandName,
        [string]$parameterName,
        [string]$wordToComplete,
        [CommandAst]$commandAst,
        [IDictionary]$fakeBoundParameters
    ) {
        $results = [List[CompletionResult]]::new()
        try {
            $keys = [PlumeCache]::Keys()
        } catch { return $results }

        $bare = $wordToComplete.Trim("'", '"')
        foreach ($key in ($keys | Sort-Object)) {
            if ($key -like "$bare*") {
                # Cache keys often contain colons / paths / spaces - always single-quote.
                $completion = "'$($key -replace "'", "''")'"
                $results.Add([CompletionResult]::new($completion, $key, 'ParameterValue', $key))
            }
        }
        return $results
    }
}

class PlumeSymbolCompleter : IArgumentCompleter {
    # Curated map of friendly name -> Unicode codepoint. Used for -Top/-Middle/-Bottom on
    # Set-PlumeMultilineConnector.
    static hidden [hashtable]$Symbols = @{
        'box-top'         = [char]0x250C   # ┌
        'box-middle'      = [char]0x2502   # │
        'box-bottom'      = [char]0x2514   # └
        'rounded-top'     = [char]0x256D   # ╭
        'rounded-bottom'  = [char]0x2570   # ╰
        'double-top'      = [char]0x2554   # ╔
        'double-middle'   = [char]0x2551   # ║
        'double-bottom'   = [char]0x255A   # ╚
        'powerline-arrow' = [char]0xE0B0
        'arrow-right'     = [char]0x2192   # →
        'arrow-up'        = [char]0x2191   # ↑
        'arrow-down'      = [char]0x2193   # ↓
    }

    [IEnumerable[CompletionResult]] CompleteArgument(
        [string]$commandName,
        [string]$parameterName,
        [string]$wordToComplete,
        [CommandAst]$commandAst,
        [IDictionary]$fakeBoundParameters
    ) {
        $results = [List[CompletionResult]]::new()
        $bare = $wordToComplete.Trim("'", '"')
        foreach ($entry in [PlumeSymbolCompleter]::Symbols.GetEnumerator() | Sort-Object Key) {
            if ($entry.Key -like "$bare*") {
                $glyph = [string]$entry.Value
                # Insert the actual glyph, but show the friendly name as the list label.
                $completion = "'$glyph'"
                $tooltip = "$($entry.Key) ($glyph)"
                $results.Add([CompletionResult]::new($completion, $entry.Key, 'ParameterValue', $tooltip))
            }
        }
        return $results
    }
}
