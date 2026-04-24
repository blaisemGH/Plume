# Pester tests for Get-PlumeKnownColor (and the back-compat alias Get-FormattedKnownColors).
# Run with: Invoke-Pester -Path .\tests\Get-PlumeKnownColor.Tests.ps1

BeforeAll {
    Import-Module "$PSScriptRoot/../Plume.psd1" -Force
}

Describe 'Get-PlumeKnownColor' {
    It 'returns one entry per unique hex code' {
        $rows = Get-PlumeKnownColor
        $rows.Count                         | Should -BeGreaterThan 100
        ($rows | Group-Object HexCode |
            Where-Object Count -gt 1)       | Should -BeNullOrEmpty
    }

    It 'includes Orchid with the correct rgb' {
        $orchid = Get-PlumeKnownColor | Where-Object Color -eq 'Orchid'
        $orchid             | Should -Not -BeNullOrEmpty
        $orchid.R           | Should -Be 218
        $orchid.G           | Should -Be 112
        $orchid.B           | Should -Be 214
        $orchid.HexCode     | Should -Be '#DA70D6'
        $orchid.Foreground  | Should -Match '38;2;218;112;214'
        $orchid.Background  | Should -Match '48;2;218;112;214'
    }

    It 'honors a custom -TextToSample value' {
        $rows = Get-PlumeKnownColor -TextToSample 'hello world'
        ($rows | Where-Object { $_.Foreground -match 'hello world' }).Count | Should -BeGreaterThan 0
    }

    It 'sorts by HexCode' {
        $rows = Get-PlumeKnownColor
        $sorted = $rows | Sort-Object HexCode
        ($rows | Select-Object -ExpandProperty HexCode) -join '|' |
            Should -Be (($sorted | Select-Object -ExpandProperty HexCode) -join '|')
    }

    It 'is callable via the back-compat alias Get-FormattedKnownColors' {
        $direct = Get-PlumeKnownColor | Measure-Object | Select-Object -ExpandProperty Count
        $alias  = Get-FormattedKnownColors | Measure-Object | Select-Object -ExpandProperty Count
        $alias | Should -Be $direct
    }
}

AfterAll {
    Remove-Module Plume -ErrorAction SilentlyContinue
}
