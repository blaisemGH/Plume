# Changelog

All notable changes to **Plume** are documented in this file. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project loosely follows
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2026-04-23

### Highlights
"Make it great again." A near-complete rewrite of the rendering pipeline, a new preset
system, render caching, a proper transient prompt, and a formal cross-module segment API.
This release also adds tab completion across the public API and dedicated cmdlets that
let consumers manage cached state without touching internal classes.

The module was also renamed from **PSPrompt** to **Plume** before reaching PSGallery.
The previous PSGallery name `PSPrompt` stays at 1.0.3 and will not receive further
updates; install `Plume` for 2.x and beyond. Cmdlets renamed `*-PSPrompt*` →
`*-Plume*`, with back-compat aliases exported for every cmdlet so existing scripts
keep working. Class names `[PSPrompt]` / `[PSPromptConfig]` / `[PSPromptCache]`
became `[Plume]` / `[PlumeConfig]` / `[PlumeCache]`; PowerShell does not support
type aliases, so scripts that reference the old type names directly must be updated.
Environment variables (`PSPROMPT_CONFIGURE_PSREADLINE`, `PSPROMPT_NERDFONT`) and the
personal config directory (`~/.pwsh/PSPrompt/`) were also renamed under the `Plume` /
`PLUME_` namespace.

### Added
- **Preset system** under `presets/` with matched Nerd Font + ASCII symbol vocabularies.
  Presets ship for `CurrentDir`, `GitBranch`, `PSVersion`, `Timestamp`, `RunDuration`.
  Add via `Add-PlumePreset -Name GitBranch`.
- **`Use-PlumeDefault`** – one-call polished setup. Styles: `Powerline`, `Minimal`,
  `Classic`. Auto-detects Nerd Font support unless `-NerdFont` / `-NoNerdFont` is forced.
- **Render cache** – new `[PlumeCache]` class with TTL. `[Plume]` exposes
  `CacheKey` (string *or* scriptblock) and `CacheTtlSeconds`. The `GitBranch` preset uses
  this to avoid re-shelling `git` on every keystroke.
- **`Clear-PlumeCache`** – wipes all cached entries by default; pass `-Key <name>` to
  invalidate one. Supports `-WhatIf` / `-Confirm`.
- **`Get-PlumeCacheEntry`** – inspect cached entries (key, value, expiry, seconds
  remaining). Supports `-Key <name>` for a single lookup.
- **`Show-PlumePreset`** – renders one or all built-in presets in both NerdFont and
  ASCII variants without modifying your active prompt; useful for browsing the library.
- **`Enable-PlumeTransient` / `Disable-PlumeTransient`** – PSReadLine-backed
  transient prompt. Default symbol is `❯` (U+276F, renders fine without a Nerd Font).
- **Cross-module segment API**: `Register-PlumeSegment`, `Get-PlumeSegment`,
  `Update-PlumeSegment`. Segments carry an `Owner` field for namespaced labels.
- **`Test-PlumeNerdFontSupport`** – heuristic + visual diagnostic.
- **`Reset-PlumeConfig`** – clears `[PlumeConfig]` state for in-session resets and
  testing.
- **`Enable-PlumeShellDefault`** – opt-in PSReadLine reconfiguration (Tab, arrow
  history, common keybindings). Replaces the silent import-time side effect from 1.0.3.
- **Tab completion across the public API**:
  - `-ForegroundColor` / `-BackgroundColor` complete from `[System.Drawing.KnownColor]`.
  - `Add-PlumePreset -Name` and `Show-PlumePreset -Name` complete from the
    registered preset list.
  - `Get-PlumeSegment -Owner` / `Update-PlumeSegment -Owner` complete from
    currently-registered owners.
  - `Get-PlumeSegment -Label` / `Update-PlumeSegment -Label` complete from current
    labels; the list is filtered to the bound `-Owner` if supplied (and labels are shown
    unqualified in that case).
  - `Clear-PlumeCache -Key` / `Get-PlumeCacheEntry -Key` complete from current
    cache contents.
  - `Set-PlumeMultilineConnector -Top` / `-Middle` / `-Bottom` complete from a curated
    glyph palette (`box-top`, `rounded-top`, `powerline-arrow`, ...).
- New `[Plume]` properties: `HideIfEmpty`, `Owner`, `CacheKey`, `CacheTtlSeconds`.

### Changed (breaking)
- **Right-aligned segments respect `HideIfEmpty` (default `$true`).** In 1.0.3 an empty
  right segment still emitted separators and stray ANSI; consumers depending on that
  behavior must set `HideIfEmpty = $false`.
- **PSReadLine is no longer reconfigured at import time.** Set
  `$env:PLUME_CONFIGURE_PSREADLINE = '1'` before import, or call
  `Enable-PlumeShellDefault` post-import to restore 1.0.3 behavior.
- **Singular-noun renames** to satisfy `PSUseSingularNouns`. The previous plural names
  remain as aliases and will be removed in a future major version:
  - `Use-PSPromptDefaults` → `Use-PlumeDefault`
  - `Enable-PSPromptShellDefaults` → `Enable-PlumeShellDefault`
  - `Set-PSPromptGroupMarkers` → `Set-PlumeGroupMarker`
  - `Get-PSPromptTemplateSamples` → `Get-PlumeTemplateSample` (also renamed from
    1.0.3's `Get-PSPromptTemplates`)
  - `Get-PowerlineSymbols` → `Get-PlumePowerlineSymbol` (also gains the `Plume`
    prefix to namespace the module's API surface)
- **`Get-FormattedKnownColors` renamed to `Get-PlumeKnownColor`.** The old name is
  preserved as an alias and remains importable; consumers should migrate to the new
  name. The alias will be removed in a future major version.
- **`[ValidateRange(1)]` attributes removed** from `[Plume].GroupID` and
  `LineToPrintOn`. The 1.0.3 attributes were interpreted as exact-value validators and
  the defaults violated them.
- **`TerminalBackgroundColor` default is `'0;0;0'`** (string), not a `[ConsoleColor]`
  enum value (which crashed the ANSI builder).
- Silent-bug fixes (see below) may shift visual output for users who relied on broken
  behavior.

### Fixed
- `[PlumeConfig]::AddTemplate` deduplication is no longer a no-op (was using `break`
  inside `ForEach-Object`).
- Group-marker grouping no longer drops every other line (missing pipe between
  `Where-Object` and `Group-Object`).
- `[PlumeConfig]::SortConfig` now actually sorts (was projecting `$_.values` on
  `KeyValuePair`).
- `InsertItemPosition` shift direction corrected.
- Right-side configs no longer leak into the left side.
- Right-side `GetPrompt` honors the same content-empty gating as the left.
- `Set-PlumeMultilineConnector`, `Set-PlumeGroupMarker`, and `Set-PlumeConfig`
  now have working implementations (were partially or entirely broken in 1.0.3).
- `templates.ps1` git lookups no longer throw on systems without git in `PATH`.
- Powerline color-flip regex tolerates additional ANSI shapes (`\[(?:[0-9]+;)*48;2;…m`).
- `[ColorRGB]::ConvertColorIntToHexCode([int])` returned 1-digit hex on values below 16
  (e.g. `255` → `'#F'`); now correctly emits `'#FF'`.
- `[ColorRGB]::ToString()` referenced lowercase `$this.red` / `green` / `blue`; the
  properties are uppercase, so the method returned `;;`. Now returns `R;G;B`.

### Removed
- ~220 lines of dead code from `public/Get-PlumePowerlineSymbol.ps1`.

### Migration notes
- If you import `Plume` and want the previous startup behavior, add this *before*
  importing:
  ```powershell
  $env:PLUME_CONFIGURE_PSREADLINE = '1'
  ```
- For a one-call modern setup:
  ```powershell
  Import-Module Plume
  Use-PlumeDefault -Style Powerline
  ```
- Modules that registered segments via `[PlumeConfig]::AddTemplate(@{...})` continue
  to work, but new code should prefer `Register-PlumeSegment -Owner '<ModuleName>'`.

## [1.0.3] - prior

Last release of the original implementation. See `PSPrompt/1.0.3/` for source. No
changelog was maintained for the 1.x line.
