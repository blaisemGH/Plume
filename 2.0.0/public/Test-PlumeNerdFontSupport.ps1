<#
.SYNOPSIS
Detect (heuristically) whether the current terminal has a Nerd Font available.

.DESCRIPTION
Order of precedence:
  1. `$env:PLUME_NERDFONT` set to '1' or '0' -> respected.
  2. `$env:NerdFont` (legacy) set to anything truthy -> $true.
  3. Common modern-terminal env vars (Windows Terminal, iTerm2, VSCode, WezTerm, Alacritty, Kitty)
     -> assume $true. Most users on those have installed a Nerd Font.
  4. Default -> $false.

This is best-effort. Pass -Visual to also print a glyph diagnostic to the host so you
can confirm by eye that the symbols render correctly.

.PARAMETER Visual
Also write a Nerd Font glyph diagnostic to the host. Without this switch the function
is silent and only returns the boolean detection result.
#>
function Test-PlumeNerdFontSupport {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [switch]$Visual
    )

    $detected = & {
        if ($env:PLUME_NERDFONT -eq '1') { return $true }
        if ($env:PLUME_NERDFONT -eq '0') { return $false }
        if ($env:NerdFont) { return $true }
        if ($env:WT_SESSION) { return $true }                      # Windows Terminal
        if ($env:TERM_PROGRAM -in 'iTerm.app','vscode','WezTerm') { return $true }
        if ($env:KITTY_WINDOW_ID) { return $true }
        if ($env:ALACRITTY_LOG -or $env:ALACRITTY_SOCKET) { return $true }
        return $false
    }

    if ($Visual) {
        $branch = [char]0xE0A0
        $folder = [char]0xF07B
        $clock  = [char]0xF017
        $chevron = [char]0xE0B0
        Write-Host ''
        Write-Host 'Nerd Font visual test:'
        Write-Host ('  Branch glyph:  ' + $branch + '  (Powerline branch, U+E0A0)')
        Write-Host ('  Folder glyph:  ' + $folder + '  (FontAwesome folder, U+F07B)')
        Write-Host ('  Clock glyph:   ' + $clock  + '  (FontAwesome clock, U+F017)')
        Write-Host ('  Chevron:       ' + $chevron + '  (Powerline right-chevron, U+E0B0)')
        Write-Host ''
        Write-Host "If those rendered as squares/question marks, install a Nerd Font from https://www.nerdfonts.com"
        Write-Host "  Windows: winget install --id DEVCOM.JetBrainsMonoNerdFont (or your favorite)"
        Write-Host "  macOS:   brew install --cask font-jetbrains-mono-nerd-font"
        Write-Host "  Linux:   see your distro's package manager"
        Write-Host ''
        Write-Host "Detection result (heuristic): $detected"
        Write-Host "Override with: `$env:PLUME_NERDFONT = '1'  # or '0' to force-disable"
    }

    return $detected
}
