#!/usr/bin/env bash
# Run in a Rex popup by ctrl+a / (see sesh.lua). The picker itself is shared
# with tmux; exec keeps fzf as the popup's foreground program.
exec "$HOME/.config/tmux/scripts/sesh-picker.sh"
