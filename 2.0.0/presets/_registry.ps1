# Canonical preset registry. Single source of truth for the list of built-in preset names.
# Updated whenever a new preset is added under presets/.
#
# This file is dot-sourced by Plume.psm1 *before* the individual preset files (which write
# into $script:PlumePresets via $script:PlumePresets[Name] = { ... }).
#
# The list here is what argument completers (Add-PlumePreset -Name <Tab>, Show-PlumePreset
# -Name <Tab>) read.

$script:PlumePresetNames = @(
    'CurrentDir'
    'GitBranch'
    'PSVersion'
    'RunDuration'
    'Timestamp'
)
