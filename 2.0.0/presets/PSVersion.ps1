# PSVersion preset. Renders the PowerShell version with italic styling.
# Cached at registration via DoNotRecalculateContentValue (the version doesn't change).

$script:PlumePresets['PSVersion'] = {
    param(
        [bool]$UseNerdFont,
        [hashtable]$Overrides = @{}
    )
    $glyph = if ($UseNerdFont) { [char]0xE795 + ' ' } else { 'PS ' }   # nf-mdi-powershell
    $version = $PSVersionTable.PSVersion.ToString()
    $params = @{
        Label                       = 'Preset.PSVersion'
        ContentFunction             = [scriptblock]::Create("'$glyph$version '")
        Alignment                   = 'Left'
        ForegroundColor             = 'White'
        BackgroundColor             = '20;90;169'
        AnsiEffects                 = 'italicize'
        ItemSeparator               = if ($UseNerdFont) { [string][char]0xE0B0 } else { '' }
        DoNotRecalculateContentValue = $true
    }
    foreach ($k in $Overrides.Keys) { $params[$k] = $Overrides[$k] }
    return $params
}
