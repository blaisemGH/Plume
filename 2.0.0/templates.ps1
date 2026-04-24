# Bundled default-templates seed for Plume 2.0.
#
# The module's psm1 will copy this file to:
#     $HOME/.pwsh/Plume/templates.ps1
# on first import (only if no file exists there). Once copied, you own it: the
# module never overwrites it.
#
# This default is intentionally small: it just defers to Use-PlumeDefault so
# new users get the curated Powerline look. Customize this file (or delete it) to
# build your own segment stack.

# Style: 'Powerline', 'Minimal', or 'Classic'. See: Get-Help Use-PlumeDefault
Use-PlumeDefault -Style Powerline

# Examples to copy/paste:
#
# # Force Nerd Font glyphs even if detection guessed wrong:
# Use-PlumeDefault -Style Powerline -NerdFont -Force
#
# # Add your own segment:
# Add-PlumeTemplateItem -Alignment Left -ContentFunction { 'hello ' } `
#     -ForegroundColor 'White' -BackgroundColor '50;50;50'
#
# # Add a single built-in preset on top of your own templates:
# Add-PlumePreset -Name GitBranch
#
# # Enable transient prompt (collapses past prompts to a single ❯):
# Enable-PlumeTransient
