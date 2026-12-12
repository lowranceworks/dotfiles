#!/usr/bin/env bash
# The tmux.sesh.conf fzf picker, run in a Rex popup (ctrl+a /, see sesh.lua).
# Rows come from the tmux config's sesh-list.sh, which only calls sesh.
set -euo pipefail

list="$HOME/.config/tmux/scripts/sesh-list.sh"

target=$(
  "$list" | fzf \
    --delimiter '\t' --with-nth 2 --accept-nth 1 \
    --no-sort --ansi --border-label ' sesh ' --prompt '⚡  ' \
    --header '  ^a all ^t running ^g configs ^x zoxide ^d kill ^f find' \
    --bind 'tab:down,btab:up' \
    --bind "ctrl-a:change-prompt(⚡  )+reload($list)" \
    --bind "ctrl-t:change-prompt(🪟  )+reload($list -t)" \
    --bind "ctrl-g:change-prompt(⚙️  )+reload($list -c)" \
    --bind "ctrl-x:change-prompt(📁  )+reload($list -z)" \
    --bind "ctrl-f:change-prompt(🔎  )+reload($list --find)" \
    --bind "ctrl-d:execute(sesh kill {1})+change-prompt(⚡  )+reload($list)" \
    --preview-window 'right:45%' \
    --preview 'sesh preview {1}'
) || exit 0

exec sesh connect "$target"
