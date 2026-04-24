# CurrentDir preset. Displays $PWD with smart truncation, ~ for $HOME, repo-name replacement
# for git roots. Cached briefly per-PWD.

$script:PlumePresets['CurrentDir'] = {
    param(
        [bool]$UseNerdFont,
        [hashtable]$Overrides = @{}
    )
    $glyphPrefix = if ($UseNerdFont) { [string][char]0xF07B + ' ' } else { '' }   # nf-fa-folder

    # Build the body with the glyph baked in via a real closure (not $script: globals,
    # which would clobber across multiple Add-PlumePreset calls with different NF settings).
    $body = & {
        param($glyph)
        return {
            param($ansi)
            $dirSep = [IO.Path]::DirectorySeparatorChar
            $regExDirSep = [regex]::Escape([string]$dirSep)
            $homeWithSep = $HOME

            $repoDir = $null
            $regexRootDir = $null
            if (Get-Command git -ErrorAction SilentlyContinue) {
                try {
                    $rootDir = git rev-parse --show-toplevel 2>$null
                    if ($rootDir) {
                        $repoDir = (Split-Path $rootDir -Leaf)
                        $regexRootDir = [regex]::Escape($rootDir)
                    }
                } catch {}
            }

            $currentPath = $PWD.Path -replace [regex]::Escape($homeWithSep), '~'
            if ($regexRootDir) {
                $currentPath = $currentPath -replace $regexRootDir, $repoDir
            }
            $currentPath = $currentPath -replace $regExDirSep, '/'

            # If more than 4 path components, collapse the middle.
            $segments = $currentPath.Split('/')
            if ($segments.Count -gt 4) {
                $first = $segments[0]
                $last3 = $segments[-3..-1]
                $currentPath = ($first, '...') + $last3 -join '/'
            }

            return $glyph + $currentPath + ' '
        }.GetNewClosure()
    } $glyphPrefix

    $params = @{
        Label           = 'Preset.CurrentDir'
        ContentFunction = $body
        Alignment       = 'Left'
        ForegroundColor = 'White'
        BackgroundColor = '40;169;120'
        ItemSeparator   = if ($UseNerdFont) { [string][char]0xE0B0 } else { '' }
        CacheKey        = { "preset.currentdir:$PWD" }
        CacheTtlSeconds = 1
    }
    foreach ($k in $Overrides.Keys) { $params[$k] = $Overrides[$k] }
    return $params
}
