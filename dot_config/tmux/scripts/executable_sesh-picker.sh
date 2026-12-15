#!/usr/bin/env bash
# The sesh fzf picker, shared by tmux (prefix+/, a display-popup in
# tmux.sesh.conf) and Rex (ctrl+a /, a popup in rex/sesh.lua through
# ~/.config/rex/scripts/sesh-picker.sh). Rows come from sesh-list.sh.
#
# Keys switch the list to one view; pressing the same key again goes back to
# the default list (the one shown on open).
set -euo pipefail

list="$HOME/.config/tmux/scripts/sesh-list.sh"
default_prompt='⚡  '

# Inside tmux a session is killed with tmux; under Rex, sesh does it.
if [[ -n "${TMUX:-}" ]]; then
  kill_cmd='tmux kill-session -t {1}'
else
  kill_cmd='sesh kill {1}'
fi

# view KEY PROMPT FLAGS...: bind KEY to reload the list with FLAGS under
# PROMPT, or back to the default list when PROMPT is already showing (fzf
# exports it to the transform command as FZF_PROMPT).
binds=()
view() {
  local key=$1 prompt=$2; shift 2
  binds+=(--bind "$key:transform:if [ \"\$FZF_PROMPT\" = '$prompt' ]; then
    echo 'change-prompt($default_prompt)+reload($list)'
  else
    echo 'change-prompt($prompt)+reload($list $*)'
  fi")
}

view ctrl-s '💻  ' -t  # open sessions: Rex's under Rex, tmux's under tmux
view ctrl-w '🌳  ' --worktrees
view ctrl-r '📚  ' --repos
view ctrl-x '📁  ' -z
view ctrl-f '🔎  ' --find

# exec, with fzf loading the list and running sesh itself, so the popup's
# foreground program is fzf: Rex's ctrl+u/d and ctrl+h/j/k/l bindings pass
# fzf's keys through, but would treat a bash parent as a shell prompt.
exec fzf \
    --with-shell 'bash -c' \
    --delimiter '\t' --with-nth 2 \
    --no-sort --ansi --border-label ' sesh ' --prompt "$default_prompt" \
    --header '  ^s sessions ^w worktrees ^r repos ^x zoxide ^f find ^d kill' \
    --bind "start:reload($list)" \
    --bind 'enter:become(sesh connect {1} || { printf "\nPress enter to close"; read -r _; })' \
    --bind 'tab:down,btab:up' \
    "${binds[@]}" \
    --bind "ctrl-d:execute($kill_cmd)+change-prompt($default_prompt)+reload($list)" \
    --preview-window 'right:45%' \
    --preview 'sesh preview {1}'
