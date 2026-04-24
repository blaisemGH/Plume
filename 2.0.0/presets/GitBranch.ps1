# GitBranch preset. The headline use-case for the cache primitive: git operations are slow,
# so we cache the rendered branch line (2s TTL) keyed on $PWD.

$script:PlumePresets['GitBranch'] = {
    param(
        [bool]$UseNerdFont,
        [hashtable]$Overrides = @{}
    )
    $branchGlyph = if ($UseNerdFont) { [string][char]0xE0A0 + ' ' } else { 'git:' }   # powerline branch
    $aheadGlyph  = if ($UseNerdFont) { [string][char]0xF062 } else { '+' }            # nf-fa-arrow_up
    $behindGlyph = if ($UseNerdFont) { [string][char]0xF063 } else { '-' }            # nf-fa-arrow_down

    $body = & {
        param($branchG, $aheadG, $behindG)
        return {
            param($ansi)
            if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return '' }

            $branchName = try { (git branch --show-current 2>$null) } catch { $null }
            if (-not $branchName) { return '' }

            # Ahead/behind. Skip if no upstream configured.
            $aheadBehind = ''
            try {
                $upstream = git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>$null
                if ($LASTEXITCODE -eq 0 -and $upstream) {
                    $counts = (git rev-list --left-right --count "$upstream...HEAD" 2>$null) -split '\s+'
                    if ($counts.Count -ge 2) {
                        $behindN = [int]$counts[0]
                        $aheadN  = [int]$counts[1]
                        $parts = @()
                        if ($aheadN  -gt 0) { $parts += "$aheadG$aheadN" }
                        if ($behindN -gt 0) { $parts += "$behindG$behindN" }
                        if ($parts) { $aheadBehind = ' ' + ($parts -join ' ') }
                    }
                }
            } catch {}

            return ($branchG + $branchName + $aheadBehind + ' ')
        }.GetNewClosure()
    } $branchGlyph $aheadGlyph $behindGlyph

    $params = @{
        Label           = 'Preset.GitBranch'
        ContentFunction = $body
        Alignment       = 'Left'
        LineToPrintOn   = 2
        NoGroup         = $true
        ForegroundColor = 'Orchid'
        AnsiEffects     = 'italicize'
        CacheKey        = { "git-branch:$PWD" }
        CacheTtlSeconds = 2
        HideIfEmpty     = $true
    }
    foreach ($k in $Overrides.Keys) { $params[$k] = $Overrides[$k] }
    return $params
}
