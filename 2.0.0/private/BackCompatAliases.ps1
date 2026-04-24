# Back-compat aliases: PSPrompt -> Plume rename (Plume 2.0.0).
# The module was renamed from PSPrompt to Plume before 2.0.0 reached PSGallery.
# Cmdlets that already shipped legacy aliases (Use-PSPromptDefault, etc.) define
# their PSPrompt-named alias inline in the cmdlet file. The remaining cmdlets get
# their PSPrompt alias here so existing scripts keep working.

Set-Alias -Name Add-PSPromptPreset            -Value Add-PlumePreset
Set-Alias -Name Add-PSPromptTemplateItem      -Value Add-PlumeTemplateItem
Set-Alias -Name Clear-PSPromptCache           -Value Clear-PlumeCache
Set-Alias -Name Disable-PSPromptTransient     -Value Disable-PlumeTransient
Set-Alias -Name Enable-PSPromptTransient      -Value Enable-PlumeTransient
Set-Alias -Name Get-PSPromptCacheEntry        -Value Get-PlumeCacheEntry
Set-Alias -Name Get-PSPromptSegment           -Value Get-PlumeSegment
Set-Alias -Name Register-PSPromptSegment      -Value Register-PlumeSegment
Set-Alias -Name Reset-PSPromptConfig          -Value Reset-PlumeConfig
Set-Alias -Name Set-PSPromptConfig            -Value Set-PlumeConfig
Set-Alias -Name Set-PSPromptMultilineConnector -Value Set-PlumeMultilineConnector
Set-Alias -Name Show-PSPromptPreset           -Value Show-PlumePreset
Set-Alias -Name Test-PSPromptNerdFontSupport  -Value Test-PlumeNerdFontSupport
Set-Alias -Name Update-PSPromptSegment        -Value Update-PlumeSegment
