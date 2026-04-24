# Timestamp preset. HH:mm:ss in 24-hour format.

$script:PlumePresets['Timestamp'] = {
    param(
        [bool]$UseNerdFont,
        [hashtable]$Overrides = @{}
    )
    $glyphPrefix = if ($UseNerdFont) { [string][char]0xF017 + ' ' } else { '' }   # nf-fa-clock_o
    $body = if ($UseNerdFont) {
        [scriptblock]::Create("'$glyphPrefix' + (Get-Date).ToString('HH:mm:ss') + ' '")
    } else {
        [scriptblock]::Create("(Get-Date).ToString('HH:mm:ss') + ' '")
    }
    $params = @{
        Label           = 'Preset.Timestamp'
        ContentFunction = $body
        Alignment       = 'Left'
        ForegroundColor = 'White'
        BackgroundColor = '210;140;40'
        ItemSeparator   = if ($UseNerdFont) { [string][char]0xE0B0 } else { '' }
    }
    foreach ($k in $Overrides.Keys) { $params[$k] = $Overrides[$k] }
    return $params
}
