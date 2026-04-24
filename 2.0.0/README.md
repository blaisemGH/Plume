# Plume

A composable, cross-platform prompt engine for PowerShell 5.1+ and PowerShell Core.
Multi-line, multi-segment, left/right alignment, Powerline-style color-flips,
optional Nerd Font glyphs, render caching, and a transient-prompt mode.

> **2.0 is a near-complete rewrite of PSPrompt 1.0.3, and the module was renamed
> from PSPrompt to Plume on the way to PSGallery.** Cmdlets renamed `*-PSPrompt*` →
> `*-Plume*`, with back-compat aliases for the old names so existing scripts keep
> working. See [CHANGELOG.md](./CHANGELOG.md) for the full list of fixes, breaking
> changes, and rename notes.

---

## Quick start

```powershell
Install-Module Plume -Scope CurrentUser
Import-Module Plume
Use-PlumeDefault -Style Powerline
```

That's it. `Use-PlumeDefault` auto-detects whether your terminal can render Nerd
Font glyphs and picks the matching symbol vocabulary; it falls back to ASCII otherwise.

### Styles

| Style       | Description                                                         |
|-------------|---------------------------------------------------------------------|
| `Powerline` | Color-flipped chevrons between segments. Default.                   |
| `Minimal`   | Single-line, plain separators, no background colors.                |
| `Classic`   | Approximation of the PSPrompt 1.0.3 default look.                   |

---

## Built-in presets

```powershell
Add-PlumePreset -Name CurrentDir
Add-PlumePreset -Name GitBranch       # cached; survives rapid keystrokes
Add-PlumePreset -Name PSVersion
Add-PlumePreset -Name Timestamp
Add-PlumePreset -Name RunDuration
```

Each preset accepts `-NerdFont` / `-NoNerdFont` to force a vocabulary, or omit both
and let `Test-PlumeNerdFontSupport` decide.

---

## Nerd Fonts

Plume does **not** ship fonts. To get the glyph variants, install any
[Nerd Font](https://www.nerdfonts.com/) and configure your terminal to use it.

Detection precedence (highest first):
1. `$env:PLUME_NERDFONT` set to `1` / `true` / `0` / `false`
2. `$env:NerdFont` (legacy, same values)
3. Terminal heuristic (`WT_SESSION`, `KITTY_WINDOW_ID`, `WEZTERM_*`, etc.)
4. Fallback: `$false`

Diagnose:

```powershell
Test-PlumeNerdFontSupport -Visual
```

---

## Transient prompt

Collapse past prompts to a single symbol after each command. Requires PSReadLine 2.2+.

```powershell
Enable-PlumeTransient                       # default: ❯
Enable-PlumeTransient -Symbol '➜'           # custom
Disable-PlumeTransient                      # restore
```

Success and error states are colored independently (PSReadLine `PromptText` array).

---

## Cross-module segments (for module authors)

Other modules can publish their own segments without poking class statics.

```powershell
# In your module:
Register-PlumeSegment -Owner 'GcpUtils' -Label 'Context' -Alignment Right -Content {
    if ([Gcp]::CurrentProject) { "gcp:$([Gcp]::CurrentProject)" }
}
```

Then mutate it from anywhere:

```powershell
Get-PlumeSegment -Owner 'GcpUtils' -Label 'Context' |
    Update-PlumeSegment -ForegroundRGB '180;180;255'
```

The legacy `[PlumeConfig]::AddTemplate(@{...})` API still works for backwards
compatibility.

---

## Render cache

Slow segment content (anything shelling out, hitting disk repeatedly, etc.) can opt
into TTL caching:

```powershell
Register-PlumeSegment -Owner 'MyMod' -Label 'Branch' `
    -Content { git rev-parse --abbrev-ref HEAD 2>$null } `
    -CacheKey { "branch:$PWD" } `
    -CacheTtlSeconds 2
```

`CacheKey` may be a string (evaluated once) or a scriptblock (evaluated per render —
required if the key depends on `$PWD` or other live state).

Manage the cache without touching `[PlumeCache]` directly:

```powershell
Clear-PlumeCache                          # nuke all cached entries
Clear-PlumeCache -Key "branch:$PWD"       # invalidate just one (tab-completes)
Get-PlumeCacheEntry                       # inspect what's currently cached
Get-PlumeCacheEntry -Key "branch:$PWD"    # one entry, with expiry metadata
```

---

## Tab completion

Plume 2.0 ships argument completers for the parameters that benefit most:

| Cmdlet                           | Parameter                       | Source                  |
|----------------------------------|----------------------------------|-------------------------|
| `Register-PlumeSegment`       | `-ForegroundColor`, `-BackgroundColor` | `[KnownColor]`         |
| `Update-PlumeSegment`         | `-ForegroundColor`, `-BackgroundColor`, `-Label` | colors + live segments |
| `Get-PlumeSegment`            | `-Owner`, `-Label`              | live registered segments |
| `Add-PlumePreset`             | `-Name`                          | preset registry         |
| `Show-PlumePreset`            | `-Name`                          | preset registry         |
| `Clear-PlumeCache`            | `-Key`                           | live cache contents     |
| `Get-PlumeCacheEntry`         | `-Key`                           | live cache contents     |
| `Set-PlumeMultilineConnector` | `-Top`, `-Middle`, `-Bottom`    | curated glyph palette   |

`-Label` on `Get-PlumeSegment` and `Update-PlumeSegment` is owner-aware: if
`-Owner Foo` is bound, the completer shows only segments owned by `Foo`, with the
`Foo.` prefix stripped.

---

## Browsing presets

```powershell
Show-PlumePreset                # preview every preset (NerdFont + ASCII variants)
Show-PlumePreset -Name GitBranch   # preview one
```

This does not modify your active prompt configuration.

---

## Opt-in PSReadLine defaults

PSPrompt 1.0.3 silently rebound Tab, arrow keys, and several other keybindings at
import time. 2.0 does **not** do this by default. To restore that behavior:

```powershell
$env:PLUME_CONFIGURE_PSREADLINE = '1'   # before Import-Module
# -- or, post-import: --
Enable-PlumeShellDefault
```

---

## Testing your changes

```powershell
Invoke-Pester -Path .\Plume\2.0.0\tests
```

---

## License

MIT.
