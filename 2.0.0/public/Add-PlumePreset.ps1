<#
.SYNOPSIS
Add a built-in Plume segment by name.

.DESCRIPTION
Built-in presets ship two symbol vocabularies: a Nerd Font version and an ASCII fallback.
By default, the vocabulary is auto-selected based on `$env:PLUME_NERDFONT` (if set) or
detected terminal env vars; pass -NerdFont/-NoNerdFont to force.

Available presets: CurrentDir, GitBranch, PSVersion, RunDuration, Timestamp.

.PARAMETER Override
Hashtable that overlays the preset's default Add-PlumeTemplateItem parameters. Use this to
tweak colors, alignment, etc. without forking the preset.

.EXAMPLE
Add-PlumePreset -Name PSVersion

.EXAMPLE
Add-PlumePreset -Name CurrentDir -Override @{ BackgroundColor = '0;128;0' }
#>
function Add-PlumePreset {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ArgumentCompleter([PlumePresetNameCompleter])]
        [string]$Name,

        [hashtable]$Override = @{},

        [switch]$NerdFont,

        [switch]$NoNerdFont
    )

    if (-not $script:PlumePresets.ContainsKey($Name)) {
        throw "Unknown preset '$Name'. Available: $($script:PlumePresets.Keys -join ', ')"
    }

    $useNf = if ($NerdFont) { $true }
             elseif ($NoNerdFont) { $false }
             else { Test-PlumeNerdFontSupport }

    $factory = $script:PlumePresets[$Name]
    $params = & $factory $useNf $Override

    [PlumeConfig]::AddTemplate($params)
}
