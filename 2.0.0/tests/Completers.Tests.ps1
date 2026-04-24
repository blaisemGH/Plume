# Pester tests for argument completers (Phase A) wired into Plume 2.0.0.
# Tests use TabExpansion2 (the real-world completion path) rather than instantiating completer
# classes directly. The completer classes live in Plume's module scope and aren't reachable
# from caller scope.
# Run with: Invoke-Pester -Path .\tests\Completers.Tests.ps1

BeforeAll {
    Import-Module "$PSScriptRoot/../Plume.psd1" -Force

    function script:Get-Completion([string]$line) {
        $res = TabExpansion2 -inputScript $line -cursorColumn $line.Length
        return @($res.CompletionMatches | ForEach-Object { $_.CompletionText })
    }
}

Describe 'Color completer' {
    BeforeEach {
        Reset-PlumeConfig
    }

    It 'completes Or* to the three orange/orchid KnownColors on -ForegroundColor' {
        $line = 'Register-PlumeSegment -Owner X -Label Y -ContentFunction { 1 } -ForegroundColor Or'
        $completions = Get-Completion $line
        $completions | Should -Contain 'Orange'
        $completions | Should -Contain 'OrangeRed'
        $completions | Should -Contain 'Orchid'
    }

    It 'works on -BackgroundColor too' {
        $line = 'Register-PlumeSegment -Owner X -Label Y -ContentFunction { 1 } -BackgroundColor Aqu'
        $completions = Get-Completion $line
        $completions | Should -Contain 'Aqua'
        $completions | Should -Contain 'Aquamarine'
    }
}

Describe 'Preset name completer' {
    It 'completes Add-PlumePreset -Name to the registered preset list' {
        $line = 'Add-PlumePreset -Name '
        $completions = Get-Completion $line
        $completions | Should -Contain 'CurrentDir'
        $completions | Should -Contain 'GitBranch'
        $completions | Should -Contain 'PSVersion'
        $completions | Should -Contain 'RunDuration'
        $completions | Should -Contain 'Timestamp'
    }

    It 'filters by prefix' {
        $line = 'Add-PlumePreset -Name R'
        $completions = Get-Completion $line
        $completions | Should -Be @('RunDuration')
    }
}

Describe 'Owner / Label completers' {
    BeforeEach {
        Reset-PlumeConfig
        Register-PlumeSegment -Owner GcpUtils -Label Project -ContentFunction { 'p' }
        Register-PlumeSegment -Owner GcpUtils -Label Account -ContentFunction { 'a' }
        Register-PlumeSegment -Owner KubectlUtils -Label Context -ContentFunction { 'c' }
    }

    It 'completes -Owner from currently registered owners' {
        $completions = Get-Completion 'Get-PlumeSegment -Owner '
        $completions | Should -Contain 'GcpUtils'
        $completions | Should -Contain 'KubectlUtils'
    }

    It 'completes -Label with fully-qualified labels when no -Owner is bound' {
        $completions = Get-Completion 'Get-PlumeSegment -Label '
        $completions | Should -Contain 'GcpUtils.Project'
        $completions | Should -Contain 'GcpUtils.Account'
        $completions | Should -Contain 'KubectlUtils.Context'
    }

    It 'completes -Label with unqualified labels when -Owner is bound' {
        $completions = Get-Completion 'Get-PlumeSegment -Owner GcpUtils -Label '
        $completions | Should -Contain 'Project'
        $completions | Should -Contain 'Account'
        $completions | Should -Not -Contain 'KubectlUtils.Context'
        $completions | Should -Not -Contain 'Context'
    }
}

Describe 'Cache key completer' {
    BeforeEach {
        [PlumeCache]::Clear()
        [PlumeCache]::Get('cache-alpha', 60, { 1 }) | Out-Null
        [PlumeCache]::Get('cache-beta',  60, { 2 }) | Out-Null
    }

    AfterEach {
        [PlumeCache]::Clear()
    }

    It 'completes Clear-PlumeCache -Key from current cache contents' {
        $completions = Get-Completion 'Clear-PlumeCache -Key cache-'
        ($completions -join '|') | Should -Match 'cache-alpha'
        ($completions -join '|') | Should -Match 'cache-beta'
    }

    It 'completes Get-PlumeCacheEntry -Key from current cache contents' {
        $completions = Get-Completion 'Get-PlumeCacheEntry -Key cache-a'
        ($completions -join '|') | Should -Match 'cache-alpha'
    }
}

AfterAll {
    Reset-PlumeConfig
    [PlumeCache]::Clear()
    Remove-Module Plume -ErrorAction SilentlyContinue
}
