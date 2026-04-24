# Pester tests for Show-PlumePreset (Phase D).
# Run with: Invoke-Pester -Path .\tests\Show-PlumePreset.Tests.ps1

BeforeAll {
    Import-Module "$PSScriptRoot/../Plume.psd1" -Force
}

Describe 'Show-PlumePreset' {
    BeforeEach {
        Reset-PlumeConfig
        # Register a sentinel segment so we can verify Show-PlumePreset doesn't trash it.
        Register-PlumeSegment -Owner Test -Label Sentinel -ContentFunction { 'sentinel' }
    }

    It 'previews all presets when -Name is omitted' {
        # Show-PlumePreset writes via Write-Host; redirect via Information stream by capturing console output
        # is awkward. Instead just verify it runs without throwing and doesn't modify the active config.
        { Show-PlumePreset 6>&1 | Out-Null } | Should -Not -Throw
        (Get-PlumeSegment -Owner Test).Count | Should -Be 1
    }

    It 'previews a single preset when -Name is supplied' {
        { Show-PlumePreset -Name PSVersion 6>&1 | Out-Null } | Should -Not -Throw
    }

    It 'previews multiple presets' {
        { Show-PlumePreset -Name PSVersion, Timestamp 6>&1 | Out-Null } | Should -Not -Throw
    }

    It 'warns and continues on unknown preset name' {
        $warnings = $null
        Show-PlumePreset -Name 'NotARealPreset' -WarningVariable warnings -WarningAction SilentlyContinue 6>&1 | Out-Null
        $warnings.Count | Should -BeGreaterThan 0
    }

    It 'restores PromptConfigsLeft / Right after running' {
        $beforeLeft  = [PlumeConfig]::PromptConfigsLeft
        $beforeRight = [PlumeConfig]::PromptConfigsRight
        Show-PlumePreset -Name CurrentDir 6>&1 | Out-Null
        [PlumeConfig]::PromptConfigsLeft  | Should -Be $beforeLeft
        [PlumeConfig]::PromptConfigsRight | Should -Be $beforeRight
    }
}

AfterAll {
    Reset-PlumeConfig
    Remove-Module Plume -ErrorAction SilentlyContinue
}
