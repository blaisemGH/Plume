# Plume root module.
# Imports public functions from public/. Classes/enums/the global `prompt` function are loaded
# via ScriptsToProcess (see manifest).

$ErrorActionPreference = 'Stop'

# Preset registry. Populated by files in presets/.
$script:PlumePresets = @{}

# Dot-source enums + classes into the module's *own* scope as well. ScriptsToProcess (see
# manifest) loads them into the caller's parse scope, but module-internal functions also need
# them; without this Get-FormattedKnownColors and other functions that reference [ColorRGB]
# can't resolve the type when invoked.
foreach ($file in @(
    (Join-Path $PSScriptRoot 'enums/enums.ps1'),
    (Join-Path $PSScriptRoot 'classes/colorRGB.ps1'),
    (Join-Path $PSScriptRoot 'classes/PlumeCache.ps1'),
    (Join-Path $PSScriptRoot 'classes/Plume.ps1')
)) {
    if (Test-Path -LiteralPath $file) { . $file }
}

# Preset registry FIRST (defines $script:PlumePresetNames - read by argument completers),
# then the individual preset definition files which write into $script:PlumePresets.
$presetRegistry = Join-Path $PSScriptRoot 'presets/_registry.ps1'
if (Test-Path -LiteralPath $presetRegistry) { . $presetRegistry }

# Argument completer classes. Reference [PlumeConfig] / [PlumeCache], so they must be
# loaded after classes/ above.
$completers = Join-Path $PSScriptRoot 'private/Completers.ps1'
if (Test-Path -LiteralPath $completers) { . $completers }

# Dot-source presets first so Add-PlumePreset can find them.
foreach ($file in (Get-ChildItem -Path (Join-Path $PSScriptRoot 'presets') -Filter '*.ps1' -ErrorAction SilentlyContinue)) {
    if ($file.Name -eq '_registry.ps1') { continue }   # already loaded
    . $file.FullName
}

# Dot-source public functions.
foreach ($file in (Get-ChildItem -Path (Join-Path $PSScriptRoot 'public') -Filter '*.ps1' -ErrorAction SilentlyContinue)) {
    . $file.FullName
}

# Back-compat aliases for the PSPrompt -> Plume rename.
$aliases = Join-Path $PSScriptRoot 'private/BackCompatAliases.ps1'
if (Test-Path -LiteralPath $aliases) { . $aliases }

# Sets up a fallback default segment so a fresh user with no profile sees something sensible.
if ([PlumeConfig]::PromptConfigsLeft.Count -lt 1) {
    [PlumeConfig]::PromptConfigsLeft.Add(-1, ([Plume]@{
        Content = { $PWD.Path + ' ' }
        HideIfEmpty = $false
    }))
}

# Honor explicit opt-in for the legacy 1.0.3 PSReadLine reconfiguration. By default we no longer
# touch the user's PSReadLine setup at import time.
if ($env:PLUME_CONFIGURE_PSREADLINE -eq '1') {
    Enable-PlumeShellDefault -Quiet
}

# First-run convenience: if the user has no ~/.pwsh/Plume/templates.ps1, drop a copy of the
# bundled one (does not auto-execute).
$localConfigDir = Join-Path $HOME '.pwsh/Plume'
$localTemplates = Join-Path $localConfigDir 'templates.ps1'
if (-not (Test-Path -LiteralPath $localTemplates)) {
    try {
        if (-not (Test-Path -LiteralPath $localConfigDir)) {
            New-Item -ItemType Directory -Path $localConfigDir -Force | Out-Null
        }
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'templates.ps1') -Destination $localTemplates -ErrorAction SilentlyContinue
    } catch {
        Write-Debug "Plume: could not seed templates.ps1: $_"
    }
}
