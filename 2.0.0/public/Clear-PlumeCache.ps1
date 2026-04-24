<#
.SYNOPSIS
Clear cached prompt segment data.

.DESCRIPTION
Plume segments registered with -CacheKey / -CacheTtlSeconds memoize their rendered output
between renders to avoid repeated slow operations (typical example: git subprocesses). Use
this cmdlet to force a refresh before the TTL expires.

By default, clears the entire cache. Pass -Key to invalidate just one entry; the -Key parameter
supports tab completion of currently cached keys.

.PARAMETER Key
The cache key to invalidate. Tab-completes from the current cache contents.

.EXAMPLE
# Force every cached segment to recompute on the next prompt render.
Clear-PlumeCache

.EXAMPLE
# Invalidate just the git-branch entry for the current directory.
Clear-PlumeCache -Key "git-branch:$PWD"
#>
function Clear-PlumeCache {
    [CmdletBinding(DefaultParameterSetName = 'All', SupportsShouldProcess, ConfirmImpact = 'Low')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Single')]
        [ArgumentCompleter([PlumeCacheKeyCompleter])]
        [string]$Key
    )

    if ($PSCmdlet.ParameterSetName -eq 'Single') {
        if ($PSCmdlet.ShouldProcess($Key, 'Invalidate cache entry')) {
            [PlumeCache]::Invalidate($Key)
        }
    } else {
        $count = [PlumeCache]::Count()
        if ($PSCmdlet.ShouldProcess("$count cached entries", 'Clear all cache entries')) {
            [PlumeCache]::Clear()
        }
    }
}
