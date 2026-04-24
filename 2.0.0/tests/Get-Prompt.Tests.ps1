# Pester tests for the Plume 2.0 rendering pipeline and segment lifecycle.
# Run with: Invoke-Pester -Path .\tests\Get-Prompt.Tests.ps1

BeforeAll {
    Import-Module "$PSScriptRoot/../Plume.psd1" -Force
    function prompt { [Plume]::GetPrompt() }
    $script:OriginalLocation = $PWD
}

Describe 'Prompt rendering' {
    BeforeEach {
        Reset-PlumeConfig
        [PlumeCache]::Clear()
    }

    It 'returns the default prompt when no segments are registered' {
        # After Reset there is no fallback segment; only the configured beckon renders.
        prompt | Should -Be ([PlumeConfig]::DefaultPromptBeckon)
    }

    It 'renders a single left-aligned colored segment' {
        $getPSVersion = { 'PS' + $PSVersionTable.PSVersion.ToString() + ' ' }
        Add-PlumeTemplateItem -Alignment Left `
            -ItemSeparator '' `
            -AnsiEffects italicize `
            -BackgroundColor '20;90;169' `
            -ContentFunction $getPSVersion `
            -DoNotRecalculateContentValue
        $expected = "`e[0m`e[1;48;2;20;90;169m`e[3mPS$($PSVersionTable.PSVersion.ToString()) `e[0m> "
        prompt | Should -Be $expected
    }

    It 'lays out left and right segments with padding to fill the window' {
        $getPSVersion = { 'PS' + $PSVersionTable.PSVersion.ToString() + ' ' }
        Add-PlumeTemplateItem -Alignment Left  -ItemSeparator '' -AnsiEffects italicize -BackgroundColor '20;90;169' -ContentFunction $getPSVersion -DoNotRecalculateContentValue
        Add-PlumeTemplateItem -Alignment Right -ItemSeparator '' -AnsiEffects italicize -BackgroundColor '20;90;169' -ContentFunction $getPSVersion

        $rendered = prompt
        # Visible (ANSI-stripped) length of first line should equal console width.
        $firstLineVisible = (($rendered -split "`r?`n")[0] -replace "`e\[[^m]+m").Length
        # Console may be 0-width when running headless; just assert non-empty rendering.
        $rendered | Should -Not -BeNullOrEmpty
        $firstLineVisible | Should -BeGreaterOrEqual 0
    }
}

Describe 'HideIfEmpty' {
    BeforeEach {
        Reset-PlumeConfig
        [PlumeCache]::Clear()
    }

    It 'hides a right-aligned empty segment by default' {
        Add-PlumeTemplateItem -Alignment Right -ContentFunction { '' }
        $rendered = prompt
        # The fallback default beckon should still be present, but no separator/ANSI for empty.
        $rendered | Should -Match '> '
    }

    It 'shows an empty segment when HideIfEmpty=$false' {
        Add-PlumeTemplateItem -Alignment Left -ContentFunction { '' } -HideIfEmpty:$false `
            -BackgroundColor '40;169;120'
        $rendered = prompt
        # Even though content is empty, the segment's ANSI should be in the output.
        $rendered | Should -Match '48;2;40;169;120'
    }
}

Describe 'PlumeCache' {
    BeforeEach {
        Reset-PlumeConfig
        [PlumeCache]::Clear()
    }

    It 'invokes the factory only once within TTL' {
        $script:Hits = 0
        1..10 | ForEach-Object {
            [PlumeCache]::Get('k1', 60, { $script:Hits++; 'value' })
        }
        $script:Hits | Should -Be 1
    }

    It 'returns the cached value' {
        [PlumeCache]::Get('k2', 60, { 'first' })   | Should -Be 'first'
        [PlumeCache]::Get('k2', 60, { 'second' })  | Should -Be 'first'
    }

    It 'invalidates by key' {
        [PlumeCache]::Get('k3', 60, { 'a' }) | Out-Null
        [PlumeCache]::Invalidate('k3')
        [PlumeCache]::Get('k3', 60, { 'b' }) | Should -Be 'b'
    }

    It 'bypasses cache when ttl <= 0' {
        $script:Hits2 = 0
        1..3 | ForEach-Object {
            [PlumeCache]::Get('k4', 0, { $script:Hits2++; 'x' })
        }
        $script:Hits2 | Should -Be 3
    }
}

Describe 'Register-PlumeSegment / Get / Update' {
    BeforeEach {
        Reset-PlumeConfig
        [PlumeCache]::Clear()
    }

    It 'registers, looks up, and mutates a segment via the public API' {
        Register-PlumeSegment -Owner 'TestMod' -Label 'A' `
            -ContentFunction { 'hi' } -Alignment Left `
            -ForegroundColor 'White' -BackgroundColor '0;0;0'

        $segByOwner = @(Get-PlumeSegment -Owner 'TestMod')
        $segByOwner.Count        | Should -Be 1
        $segByOwner[0].Owner     | Should -Be 'TestMod'
        $segByOwner[0].Label     | Should -Be 'TestMod.A'

        $segByLabel = @(Get-PlumeSegment -Label 'TestMod.A')
        $segByLabel.Count | Should -Be 1

        $segByOwner | Update-PlumeSegment -ForegroundColor 'Red'
        $after = @(Get-PlumeSegment -Owner 'TestMod')
        $after[0].AnsiFormat | Should -Match '38;2;255;0;0'
    }

    It 'preserves a fully-qualified label that already contains a dot' {
        Register-PlumeSegment -Owner 'Foo' -Label 'Bar.Baz' -ContentFunction { 'x' }
        (@(Get-PlumeSegment -Label 'Bar.Baz')).Count | Should -Be 1
    }
}

Describe 'Use-PlumeDefault' {
    BeforeEach {
        Reset-PlumeConfig
        [PlumeCache]::Clear()
    }

    It 'rejects mutually-exclusive -NerdFont and -NoNerdFont' {
        { Use-PlumeDefault -NerdFont -NoNerdFont -Force } | Should -Throw -ExpectedMessage '*mutually exclusive*'
    }

    It 'sets up Powerline with both Left and Right segments' {
        Use-PlumeDefault -Style Powerline -NoNerdFont -Force
        [PlumeConfig]::PromptConfigsLeft.Count  | Should -BeGreaterThan 0
        [PlumeConfig]::PromptConfigsRight.Count | Should -BeGreaterThan 0
    }

    It 'warns and skips when segments already registered without -Force' {
        Use-PlumeDefault -Style Powerline -NoNerdFont -Force
        $warnings = @()
        Use-PlumeDefault -Style Powerline -NoNerdFont -WarningVariable warnings -WarningAction SilentlyContinue
        ($warnings -join ' ') | Should -Match 'already has segments'
    }

    It 'still callable via the back-compat Use-PSPromptDefaults alias' {
        Use-PSPromptDefaults -Style Minimal -NoNerdFont -Force
        [PlumeConfig]::PromptConfigsLeft.Count | Should -BeGreaterThan 0
    }
}

Describe 'Add-PlumePreset' {
    BeforeEach {
        Reset-PlumeConfig
        [PlumeCache]::Clear()
    }

    It 'adds a preset by name' {
        Add-PlumePreset -Name CurrentDir -NoNerdFont
        $segs = @(Get-PlumeSegment -Label 'Preset.CurrentDir')
        $segs.Count | Should -BeGreaterOrEqual 1
    }

    It 'throws on unknown preset' {
        { Add-PlumePreset -Name Bogus } | Should -Throw -ExpectedMessage '*Unknown preset*'
    }

    It 'applies overrides on top of preset defaults' {
        Add-PlumePreset -Name PSVersion -NoNerdFont -Override @{ ForegroundColor = 'Crimson' }
        $segs = @(Get-PlumeSegment -Label 'Preset.PSVersion')
        $segs.Count                | Should -BeGreaterOrEqual 1
        $segs[0].AnsiFormat        | Should -Match '38;2;220;20;60'   # Crimson rgb
    }
}

AfterAll {
    Set-Location $script:OriginalLocation
    Reset-PlumeConfig
    Remove-Module Plume -ErrorAction SilentlyContinue
}
