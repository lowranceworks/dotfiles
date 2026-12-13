#!/usr/bin/env bash
# The tmux.sesh.conf fzf picker, run in a Rex popup (ctrl+a /, see sesh.lua).
# Rows come from the tmux config's sesh-list.sh, which only calls sesh.
set -euo pipefail

list="$HOME/.config/tmux/scripts/sesh-list.sh"

# exec, with fzf loading the list and running sesh itself, so the popup's
# foreground program is fzf: Rex's ctrl+u/d and ctrl+h/j/k/l bindings pass
# fzf's keys through, but would treat a bash parent as a shell prompt.
exec fzf \
    --with-shell 'bash -c' \
    --delimiter '\t' --with-nth 2 \
    --no-sort --ansi --border-label ' sesh ' --prompt '⚡  ' \
    --header '  ^s all ^t running ^w worktrees ^g configs ^x zoxide ^d kill ^f find' \
    --bind "start:reload($list)" \
    --bind 'enter:become(sesh connect {1} || { printf "\nPress enter to close"; read -r _; })' \
    --bind 'tab:down,btab:up' \
    --bind "ctrl-s:change-prompt(⚡  )+reload($list)" \
    --bind "ctrl-t:change-prompt(🪟  )+reload($list -t)" \
    --bind "ctrl-w:change-prompt(🌳  )+reload($list --worktrees)" \
    --bind "ctrl-g:change-prompt(⚙️  )+reload($list -c)" \
    --bind "ctrl-x:change-prompt(📁  )+reload($list -z)" \
    --bind "ctrl-f:change-prompt(🔎  )+reload($list --find)" \
    --bind "ctrl-d:execute(sesh kill {1})+change-prompt(⚡  )+reload($list)" \
    --preview-window 'right:45%' \
    --preview 'sesh preview {1}'
