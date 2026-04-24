<#
.SYNOPSIS
Inspect entries in the Plume segment render cache.

.DESCRIPTION
Returns one PSCustomObject per cached entry with Key, Value, ExpiresAt, SecondsRemaining,
and IsExpired. Useful when troubleshooting why a segment looks stale or when figuring out
the exact key to pass to Clear-PlumeCache -Key.

With -Key, returns only that one entry (or nothing if not cached).

.EXAMPLE
Get-PlumeCacheEntry

.EXAMPLE
Get-PlumeCacheEntry -Key "git-branch:$PWD"
#>
function Get-PlumeCacheEntry {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [ArgumentCompleter([PlumeCacheKeyCompleter])]
        [string]$Key
    )

    if ($PSBoundParameters.ContainsKey('Key')) {
        $entry = [PlumeCache]::Inspect($Key)
        if ($entry) { return $entry }
        return
    }

    foreach ($k in [PlumeCache]::Keys()) {
        [PlumeCache]::Inspect($k)
    }
}
