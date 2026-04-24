# Pester tests for Clear-PlumeCache and Get-PlumeCacheEntry (Phase B cmdlets).
# Run with: Invoke-Pester -Path .\tests\Cache.Tests.ps1

BeforeAll {
    Import-Module "$PSScriptRoot/../Plume.psd1" -Force
}

Describe 'Get-PlumeCacheEntry' {
    BeforeEach {
        [PlumeCache]::Clear()
        [PlumeCache]::Get('alpha', 60, { 'value-alpha' }) | Out-Null
        [PlumeCache]::Get('beta',  60, { 'value-beta' })  | Out-Null
    }

    It 'returns one entry per cached key when called without -Key' {
        $entries = Get-PlumeCacheEntry
        $entries.Count | Should -Be 2
        ($entries | ForEach-Object Key | Sort-Object) | Should -Be @('alpha','beta')
    }

    It 'returns the right metadata fields' {
        $entry = Get-PlumeCacheEntry -Key 'alpha'
        $entry              | Should -Not -BeNullOrEmpty
        $entry.Key          | Should -Be 'alpha'
        $entry.Value        | Should -Be 'value-alpha'
        $entry.IsExpired    | Should -BeFalse
        $entry.SecondsRemaining | Should -BeGreaterThan 0
        $entry.ExpiresAt    | Should -BeOfType ([datetime])
    }

    It 'returns nothing for an unknown key' {
        Get-PlumeCacheEntry -Key 'nope' | Should -BeNullOrEmpty
    }
}

Describe 'Clear-PlumeCache' {
    BeforeEach {
        [PlumeCache]::Clear()
        [PlumeCache]::Get('alpha', 60, { 'value-alpha' }) | Out-Null
        [PlumeCache]::Get('beta',  60, { 'value-beta' })  | Out-Null
    }

    It 'clears all entries by default' {
        [PlumeCache]::Count() | Should -Be 2
        Clear-PlumeCache -Confirm:$false
        [PlumeCache]::Count() | Should -Be 0
    }

    It 'clears only the specified key with -Key' {
        Clear-PlumeCache -Key 'alpha' -Confirm:$false
        [PlumeCache]::Count() | Should -Be 1
        [PlumeCache]::Inspect('alpha') | Should -BeNullOrEmpty
        [PlumeCache]::Inspect('beta')  | Should -Not -BeNullOrEmpty
    }

    It 'is a no-op for an unknown -Key (does not throw, does not clear others)' {
        { Clear-PlumeCache -Key 'does-not-exist' -Confirm:$false } | Should -Not -Throw
        [PlumeCache]::Count() | Should -Be 2
    }

    It 'supports -WhatIf without modifying state' {
        Clear-PlumeCache -WhatIf
        [PlumeCache]::Count() | Should -Be 2
    }
}

AfterAll {
    [PlumeCache]::Clear()
    Remove-Module Plume -ErrorAction SilentlyContinue
}
