#!/bin/bash

# Required parameters:
# @vicinae.schemaVersion 1
# @vicinae.title dotfiles
# @vicinae.mode silent

# Optional parameters:
# @vicinae.icon 🤖

# Documentation:
# @vicinae.description Open dotfiles
# @vicinae.author joshmedeski
# @vicinae.authorURL https://github.com/joshmedeski

# sesh drives Rex when REX_BLOCK is set (as sesh's own Rex recipe does from
# outside a terminal); switching needs Rex's Remote Control.
open -a "Rex"
REX_BLOCK=rex /opt/homebrew/bin/sesh connect "dotfiles"
