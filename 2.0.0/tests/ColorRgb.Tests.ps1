# Pester tests for the ColorRGB class.
# Run with: Invoke-Pester -Path .\tests\ColorRgb.Tests.ps1

BeforeAll {
    Import-Module "$PSScriptRoot/../Plume.psd1" -Force
}

Describe 'ColorRGB' {
    Context 'TryParseString' {
        It 'parses semicolon-separated rgb' {
            $c = [ColorRGB]::TryParseString('255;128;64')
            $c.R | Should -Be 255
            $c.G | Should -Be 128
            $c.B | Should -Be 64
        }
        It 'parses ANSI-embedded rgb (38;2;R;G;B)' {
            $c = [ColorRGB]::TryParseString('38;2;10;20;30')
            $c.R | Should -Be 10
            $c.G | Should -Be 20
            $c.B | Should -Be 30
        }
        It 'parses 6-digit hex codes' {
            $c = [ColorRGB]::TryParseString('#FF8040')
            $c.R | Should -Be 255
            $c.G | Should -Be 128
            $c.B | Should -Be 64
        }
        It 'parses .NET KnownColor names' {
            $c = [ColorRGB]::TryParseString('Crimson')
            $c.R | Should -Be 220
            $c.G | Should -Be 20
            $c.B | Should -Be 60
        }
        It 'returns $null for unrecognized input' {
            [ColorRGB]::TryParseString('not-a-color') | Should -BeNullOrEmpty
        }
    }

    Context 'ConvertColorRGBToAnsi' {
        It 'emits a foreground sequence' {
            $c = [ColorRGB]::new(10, 20, 30)
            $c.ConvertColorRGBToAnsi($false) | Should -Be "`e[1;38;2;10;20;30m"
        }
        It 'emits a background sequence' {
            $c = [ColorRGB]::new(10, 20, 30)
            $c.ConvertColorRGBToAnsi($true) | Should -Be "`e[1;48;2;10;20;30m"
        }
    }

    Context 'ConvertColorIntToHexCode' {
        It 'converts a single byte to two hex digits' {
            [ColorRGB]::ConvertColorIntToHexCode(255) | Should -Be '#FF'
            [ColorRGB]::ConvertColorIntToHexCode(0)   | Should -Be '#00'
            [ColorRGB]::ConvertColorIntToHexCode(16)  | Should -Be '#10'
        }
        It 'converts three bytes to a 6-digit hex string' {
            [ColorRGB]::ConvertColorIntToHexCode(255, 128, 64) | Should -Be '#FF8040'
        }
    }

    Context 'ToString' {
        It 'returns r;g;b' {
            ([ColorRGB]::new(1, 2, 3)).ToString() | Should -Be '1;2;3'
        }
    }
}

AfterAll {
    Remove-Module Plume -ErrorAction SilentlyContinue
}
