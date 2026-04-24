# RunDuration preset. Reads Get-History to display the last command's runtime.

$script:PlumePresets['RunDuration'] = {
    param(
        [bool]$UseNerdFont,
        [hashtable]$Overrides = @{}
    )
    $glyphPrefix = if ($UseNerdFont) { [string][char]0xF252 + ' ' } else { '' }   # nf-fa-hourglass_half

    $body = & {
        param($glyph)
        return {
            $h = Get-History
            if (-not $h) { return '' }
            try {
                $d = $h[-1].Duration
                $fmt = switch ($d) {
                    { $_.Days }    { '{0}d {1}h{2}m{3}.{4}s' -f $d.Days, $d.Hours, $d.Minutes, $d.Seconds, $d.Milliseconds; break }
                    { $_.Hours }   { '{0}h{1}m{2}.{3}s'     -f $d.Hours, $d.Minutes, $d.Seconds, $d.Milliseconds; break }
                    { $_.Minutes } { '{0}m{1}.{2}s'         -f $d.Minutes, $d.Seconds, $d.Milliseconds; break }
                    { $_.Seconds } { '{0}.{1}s'             -f $d.Seconds, $d.Milliseconds; break }
                    default        { '{0}ms'                -f $d.Milliseconds }
                }
                return ($glyph + $fmt + ' ')
            } catch { return '' }
        }.GetNewClosure()
    } $glyphPrefix

    $params = @{
        Label           = 'Preset.RunDuration'
        ContentFunction = $body
        Alignment       = 'Left'
        ForegroundColor = 'White'
        BackgroundColor = '150;30;65'
        ItemSeparator   = if ($UseNerdFont) { [string][char]0xE0B0 } else { '' }
        HideIfEmpty     = $true
    }
    foreach ($k in $Overrides.Keys) { $params[$k] = $Overrides[$k] }
    return $params
}
