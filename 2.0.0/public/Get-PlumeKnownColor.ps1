using namespace System.Drawing

<#
.SYNOPSIS
List the .NET KnownColor palette with formatted ANSI samples for foreground and background.

.DESCRIPTION
Returns one row per unique color (deduplicated by hex code) with R/G/B values and ready-made
ANSI sample strings you can echo to verify how each color will render in your terminal. Useful
for picking -ForegroundColor / -BackgroundColor values for Register-PlumeSegment.

.PARAMETER TextToSample
The text to embed in the sample strings (default 'Sample Text').

.EXAMPLE
Get-PlumeKnownColor | Select-Object Color, HexCode, Foreground

.EXAMPLE
Get-PlumeKnownColor -TextToSample 'Plume' | Format-Table Color, Background -AutoSize
#>
function Get-PlumeKnownColor {
    [CmdletBinding()]
    param(
        [string]$TextToSample = 'Sample Text'
    )
    [KnownColor].GetEnumNames() | ForEach-Object {
        $color = [Color]$_
        $red = $color.R
        $green = $color.G
        $blue = $color.B
        $exampleForeground = "`e[1;38;2;$red;$green;${blue}m$TextToSample"
        $exampleBackground = "`e[1;48;2;$red;$green;${blue}m$TextToSample"

        [PSCustomObject]@{
            Color = $color.Name
            HexCode = [ColorRGB]::ConvertColorIntToHexCode($red, $green, $blue)
            R = $red
            G = $green
            B = $blue
            Background = $exampleBackground + '     '
            Foreground = $exampleForeground
        }
    } | Group-Object HexCode | # Group to remove duplicates.
        ForEach-Object {
            $_.group[0] # Only take first entry in duplicates
        } |
        Sort-Object HexCode
}

# Backward-compatibility alias for the pre-2.0.0 name. Removed in a future major version.
Set-Alias -Name Get-FormattedKnownColors -Value Get-PlumeKnownColor
Set-Alias -Name Get-PSPromptKnownColor   -Value Get-PlumeKnownColor
