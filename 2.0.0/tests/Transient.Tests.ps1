Describe 'Enable-PlumeTransient / Disable-PlumeTransient' {

    BeforeAll {
        # PSReadLine PromptText only exists 2.2+; skip the whole file if older or missing.
        $prl = Get-Module PSReadLine -ListAvailable |
            Sort-Object Version -Descending |
            Select-Object -First 1
        if (-not $prl -or $prl.Version -lt [version]'2.2.0') {
            throw [Microsoft.PowerShell.Commands.WriteErrorException]::new(
                "PSReadLine 2.2+ required for transient prompt tests; found $($prl.Version)."
            )
        }
        Import-Module PSReadLine -MinimumVersion 2.2.0 -Force
        Import-Module "$PSScriptRoot\..\Plume.psd1" -Force

        # Snapshot original setting so Describe leaves the host clean.
        $script:OriginalPromptText = (Get-PSReadLineOption).PromptText
    }

    AfterAll {
        if ($script:OriginalPromptText) {
            Set-PSReadLineOption -PromptText $script:OriginalPromptText
        }
    }

    BeforeEach {
        # Force a known starting PromptText so each test is isolated.
        Set-PSReadLineOption -PromptText 'BASELINE> '
    }

    It 'sets PromptText to two colored variants (success + error)' {
        Enable-PlumeTransient
        $pt = (Get-PSReadLineOption).PromptText
        $pt.Count | Should -Be 2
        # Both variants should contain the default U+276F symbol and an ANSI reset.
        foreach ($entry in $pt) {
            $entry | Should -Match ([regex]::Escape([string][char]0x276F))
            $entry | Should -Match "`e\[0m"
        }
        # Success variant should be green-ish, error variant red-ish.
        $pt[0] | Should -Match '38;2;115;195;55'
        $pt[1] | Should -Match '38;2;220;60;60'
    }

    It 'honors -Symbol override' {
        Enable-PlumeTransient -Symbol '$$ '
        $pt = (Get-PSReadLineOption).PromptText
        foreach ($entry in $pt) { $entry | Should -Match ([regex]::Escape('$$ ')) }
    }

    It 'honors -ScriptBlock override' {
        Enable-PlumeTransient -ScriptBlock { 'CUSTOM!' }
        $pt = (Get-PSReadLineOption).PromptText
        foreach ($entry in $pt) { $entry | Should -Match 'CUSTOM!' }
    }

    It 'restores prior PromptText on Disable' {
        Set-PSReadLineOption -PromptText 'PRIOR> '
        Enable-PlumeTransient
        (Get-PSReadLineOption).PromptText[0] | Should -Not -Be 'PRIOR> '
        Disable-PlumeTransient
        (Get-PSReadLineOption).PromptText | Should -Be 'PRIOR> '
    }
}
