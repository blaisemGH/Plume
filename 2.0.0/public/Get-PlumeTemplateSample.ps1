<#
.SYNOPSIS
Returns a hashtable of sample scriptblocks suitable for Add-PlumeTemplateItem -ContentFunction.

.DESCRIPTION
Discovery helper. Each value is a scriptblock; pass them as -ContentFunction.

.EXAMPLE
$samples = Get-PlumeTemplateSample
Add-PlumeTemplateItem -ContentFunction $samples.PowerShellVersion -ForegroundColor DeepSkyBlue
#>
function Get-PlumeTemplateSample {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    $latestInvocationDuration = {
        $history = Get-History
        if (-not $history) { return '' }
        $d = $history[-1].Duration
        switch ($d) {
            { $_.Days }     { '{0}d {1}h{2}m{3}.{4}s' -f $d.Days, $d.Hours, $d.Minutes, $d.Seconds, $d.Milliseconds; break }
            { $_.Hours }    { '{0}h{1}m{2}.{3}s'     -f $d.Hours, $d.Minutes, $d.Seconds, $d.Milliseconds; break }
            { $_.Minutes }  { '{0}m{1}.{2}s'         -f $d.Minutes, $d.Seconds, $d.Milliseconds; break }
            { $_.Seconds }  { '{0}.{1}s'             -f $d.Seconds, $d.Milliseconds; break }
            default         { '{0}ms'                -f $d.Milliseconds }
        }
    }
    $powershellVersion = { $PSVersionTable.PSVersion.ToString() }
    $currentTimestamp = { (Get-Date).ToString('HH:mm:ss') }
    $currentDirectory = { $PWD.Path }
    $gitBranch = {
        if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return '' }
        try { git branch --show-current 2>$null } catch { '' }
    }

    return @{
        latestInvocationDuration = $latestInvocationDuration
        powershellVersion        = $powershellVersion
        currentTimestamp         = $currentTimestamp
        currentDirectory         = $currentDirectory
        gitBranch                = $gitBranch
    }
}

# Backward-compatibility alias for the pre-2.0.0 name. Removed in a future major version.
Set-Alias -Name Get-PSPromptTemplateSamples -Value Get-PlumeTemplateSample
Set-Alias -Name Get-PSPromptTemplateSample  -Value Get-PlumeTemplateSample
