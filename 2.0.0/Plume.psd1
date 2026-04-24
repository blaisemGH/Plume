@{
    RootModule = 'Plume.psm1'
    ModuleVersion = '2.0.0'
    CompatiblePSEditions = 'Desktop', 'Core'
    GUID = '5b3ad961-9bf4-4f35-8d08-6798e39dea82'
    Author = 'Blaise Mullenix'
    CompanyName = 'Blaise Mullenix'
    Copyright = '(c) Blaise Mullenix. All rights reserved.'
    Description = 'A pure-PowerShell, cross-platform prompt framework. Compose your prompt from scriptblock segments with full in-process access to module state. Includes Powerline-style presets, transient prompt collapse, render caching, and a formal cross-module segment API. No subprocess cost per render.'
    PowerShellVersion = '5.1'

    # Loaded into caller scope at parse time. Required for class type-references to resolve from
    # consumer scripts without forcing every consumer to use `using module`. See AGENTS.md.
    # Also includes private/prompt.ps1 because the global `prompt` function must be defined in
    # caller scope to override the host's prompt.
    ScriptsToProcess = @(
        'enums\enums.ps1',
        'classes\colorRGB.ps1',
        'classes\PlumeCache.ps1',
        'classes\Plume.ps1',
        'private\prompt.ps1'
    )

    FunctionsToExport = @(
        'Add-PlumePreset',
        'Add-PlumeTemplateItem',
        'Clear-PlumeCache',
        'Disable-PlumeTransient',
        'Enable-PlumeShellDefault',
        'Enable-PlumeTransient',
        'Get-PlumeCacheEntry',
        'Get-PlumeKnownColor',
        'Get-PlumePowerlineSymbol',
        'Get-PlumeSegment',
        'Get-PlumeTemplateSample',
        'Register-PlumeSegment',
        'Reset-PlumeConfig',
        'Set-PlumeConfig',
        'Set-PlumeGroupMarker',
        'Set-PlumeMultilineConnector',
        'Show-PlumePreset',
        'Test-PlumeNerdFontSupport',
        'Update-PlumeSegment',
        'Use-PlumeDefault'
    )
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @(
        # Legacy 1.0.3-era aliases.
        'Enable-PSPromptShellDefaults',
        'Get-FormattedKnownColors',
        'Get-PowerlineSymbols',
        'Get-PSPromptTemplateSamples',
        'Set-PSPromptGroupMarkers',
        'Use-PSPromptDefaults',
        # PSPrompt -> Plume back-compat aliases (rename happened just before 2.0.0
        # reached PSGallery; these keep existing scripts working).
        'Add-PSPromptPreset',
        'Add-PSPromptTemplateItem',
        'Clear-PSPromptCache',
        'Disable-PSPromptTransient',
        'Enable-PSPromptShellDefault',
        'Enable-PSPromptTransient',
        'Get-PSPromptCacheEntry',
        'Get-PSPromptKnownColor',
        'Get-PSPromptPowerlineSymbol',
        'Get-PSPromptSegment',
        'Get-PSPromptTemplateSample',
        'Register-PSPromptSegment',
        'Reset-PSPromptConfig',
        'Set-PSPromptConfig',
        'Set-PSPromptGroupMarker',
        'Set-PSPromptMultilineConnector',
        'Show-PSPromptPreset',
        'Test-PSPromptNerdFontSupport',
        'Update-PSPromptSegment',
        'Use-PSPromptDefault'
    )

    FileList = @(
        'Plume.psd1',
        'Plume.psm1',
        'CHANGELOG.md',
        'LICENSE',
        'README.md',
        'templates.ps1',
        'classes\colorRGB.ps1',
        'classes\Plume.ps1',
        'classes\PlumeCache.ps1',
        'enums\enums.ps1',
        'private\BackCompatAliases.ps1',
        'private\Completers.ps1',
        'private\prompt.ps1',
        'presets\_registry.ps1',
        'presets\CurrentDir.ps1',
        'presets\GitBranch.ps1',
        'presets\PSVersion.ps1',
        'presets\RunDuration.ps1',
        'presets\Timestamp.ps1',
        'public\Add-PlumePreset.ps1',
        'public\Add-PlumeTemplateItem.ps1',
        'public\Clear-PlumeCache.ps1',
        'public\Disable-PlumeTransient.ps1',
        'public\Enable-PlumeShellDefault.ps1',
        'public\Enable-PlumeTransient.ps1',
        'public\Get-PlumeCacheEntry.ps1',
        'public\Get-PlumeKnownColor.ps1',
        'public\Get-PlumePowerlineSymbol.ps1',
        'public\Get-PlumeSegment.ps1',
        'public\Get-PlumeTemplateSample.ps1',
        'public\Register-PlumeSegment.ps1',
        'public\Reset-PlumeConfig.ps1',
        'public\Set-PlumeConfig.ps1',
        'public\Set-PlumeGroupMarker.ps1',
        'public\Set-PlumeMultilineConnector.ps1',
        'public\Show-PlumePreset.ps1',
        'public\Test-PlumeNerdFontSupport.ps1',
        'public\Update-PlumeSegment.ps1',
        'public\Use-PlumeDefault.ps1'
    )

    PrivateData = @{
        PSData = @{
            Tags = @(
                'Prompt',
                'PSReadLine',
                'Powerline',
                'Starship',
                'Theme',
                'CrossPlatform',
                'Windows',
                'Linux',
                'macOS',
                'PSEdition_Core',
                'PSEdition_Desktop'
            )
            LicenseUri = 'https://opensource.org/licenses/MIT'
            ProjectUri = 'https://github.com/anomalyco/powershell-modules'
            ReleaseNotes = @'
2.0.0 - "Make it great again" release.

Module rename: PSPrompt -> Plume.
- The module is published to PSGallery as "Plume" starting with 2.0.0. The previous
  PSGallery name "PSPrompt" stays at 1.0.3 and will not receive further updates.
- Cmdlets renamed *-PSPrompt* -> *-Plume*. Back-compat aliases are exported for every
  cmdlet, so existing scripts that call the old names keep working.
- Class names changed: [PSPrompt] -> [Plume], [PSPromptConfig] -> [PlumeConfig],
  [PSPromptCache] -> [PlumeCache]. PowerShell does not support type aliases, so
  scripts that reference the old type names directly must be updated.
- Environment variables renamed: PSPROMPT_CONFIGURE_PSREADLINE -> PLUME_CONFIGURE_PSREADLINE,
  PSPROMPT_NERDFONT -> PLUME_NERDFONT.
- Personal config directory moved: ~/.pwsh/PSPrompt/ -> ~/.pwsh/Plume/.

Breaking changes:
- Right-aligned segments returning empty content are now hidden (HideIfEmpty defaults to true).
  In 1.0.3 they emitted stray ANSI/separators.
- The PSReadLine reconfiguration that 1.0.3 ran silently at import time is now opt-in via
  Enable-PlumeShellDefault or `$env:PLUME_CONFIGURE_PSREADLINE = '1'` set before import.
- Get-PSPromptTemplates renamed to Get-PlumeTemplateSample (matches manifest export).
- ValidateRange attributes on Plume.GroupID/LineToPrintOn removed; values are now informally
  expected to be non-negative.
- Several silent-bug fixes (group markers spanning multiple lines, item-position resolution,
  duplicate detection) may produce different output for users relying on the old buggy behavior.

New features:
- Built-in preset system (CurrentDir, GitBranch, PSVersion, Timestamp, RunDuration) with
  matched Nerd Font and ASCII symbol vocabularies.
- Use-PlumeDefault for one-call polished setup.
- Render-cache primitive (CacheKey + CacheTtlSeconds) used by the GitBranch preset.
- Enable-PlumeTransient / Disable-PlumeTransient.
- Register-PlumeSegment / Get-PlumeSegment / Update-PlumeSegment for cross-module use.
- Test-PlumeNerdFontSupport for end-user diagnostic.
- Reset-PlumeConfig for in-session resets.
'@
        }
    }
}
