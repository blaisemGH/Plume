using namespace System.Collections.Generic

<#
.SYNOPSIS
Render-cache primitive for Plume segments.

.DESCRIPTION
Segment authors set CacheKey and CacheTtlSeconds on their PlumeItem; Plume's runtime
calls [PlumeCache]::Get($key, $ttl, $factory) to fetch a memoized value.

The cache is process-scoped, single-threaded (prompt rendering is single-threaded per session),
and uses monotonic ticks for TTL. Sub-millisecond per lookup; ~50 LOC.

Example:
    Add-PlumeTemplateItem `
        -Label 'GitBranch' `
        -ContentFunction { (Get-CachedGitBranch).Name } `
        -CacheKey "git-branch:`$PWD" `
        -CacheTtlSeconds 2
#>
class PlumeCache {
    static hidden [Dictionary[string, object]]$Entries = [Dictionary[string, object]]::new()

    static [object] Get([string]$key, [int]$ttlSeconds, [scriptblock]$factory) {
        if (-not $key) { return (& $factory) }
        if ($ttlSeconds -le 0) { return (& $factory) }

        $now = [DateTime]::UtcNow.Ticks
        $entry = $null
        if ([PlumeCache]::Entries.TryGetValue($key, [ref]$entry)) {
            if ($entry.ExpiresAtTicks -gt $now) {
                return $entry.Value
            }
        }

        $value = & $factory
        [PlumeCache]::Entries[$key] = [PSCustomObject]@{
            Value = $value
            ExpiresAtTicks = $now + ($ttlSeconds * [TimeSpan]::TicksPerSecond)
        }
        return $value
    }

    static [void] Invalidate([string]$key) {
        [void][PlumeCache]::Entries.Remove($key)
    }

    static [void] Clear() {
        [PlumeCache]::Entries.Clear()
    }

    static [int] Count() {
        return [PlumeCache]::Entries.Count
    }

    # Returns a snapshot of the currently cached keys (no expiry filtering).
    # Used by the cache-key argument completer.
    static [string[]] Keys() {
        return @([PlumeCache]::Entries.Keys)
    }

    # Returns the cached value plus expiry metadata, or $null if the key is unknown.
    # Used by Get-PlumeCacheEntry.
    static [object] Inspect([string]$key) {
        $entry = $null
        if (-not [PlumeCache]::Entries.TryGetValue($key, [ref]$entry)) {
            return $null
        }
        $remainingTicks = $entry.ExpiresAtTicks - [DateTime]::UtcNow.Ticks
        $secondsRemaining = if ($remainingTicks -gt 0) { [Math]::Round($remainingTicks / [TimeSpan]::TicksPerSecond, 2) } else { 0 }
        return [PSCustomObject]@{
            Key              = $key
            Value            = $entry.Value
            ExpiresAt        = [DateTime]::new($entry.ExpiresAtTicks, [DateTimeKind]::Utc).ToLocalTime()
            SecondsRemaining = $secondsRemaining
            IsExpired        = ($remainingTicks -le 0)
        }
    }
}
