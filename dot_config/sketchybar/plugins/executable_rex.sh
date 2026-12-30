#!/usr/bin/env bash

# Keeps the rex.session and rex.branch items on Rex's active session. Rex
# titles its window "<tab title> - <session label>", e.g.
# "fish - lowranceworks/dotfiles".
#
# Started by items/rex.sh as `rex.sh --watch`, it sleeps on a FIFO that wakes
# it for:
#   - `rex events`: tabs switched, opened, closed, or changing directory in
#     the shown session (re-reads the active tab's directory with
#     rex-session.lua)
#   - AeroSpace's on-focus-changed, through `rex.sh --poke`
# Rex has no event for switching sessions, so it also re-reads the title
# every 0.2s while Rex is focused (1s otherwise), and sets the items only
# when something changes. It exits once SketchyBar does (checked by querying
# the item; pgrep can fail mid-reload).
#
# The session reads like the starship prompt (starship/starship.toml): the
# name in Green, then, from git in the active tab's directory, the branch
# and its icon in Pink (the prompt's "purple", ANSI 5 in Rex's theme):
#   worktree   <repo>  <branch> nf-md-pine_tree U+F0405
#   checkout   <repo>  <branch> nf-dev-git_branch U+E725
#   otherwise  <session label's last component>
# Sesh keeps <parent>/<name> session names, unique across orgs; only the bar
# drops the parent.
# rex.branch draws the branch as its icon and the glyph as its label, so the
# glyph comes after. Glyphs as UTF-8 bytes so the script stays ASCII.
fifo="$HOME/.cache/sketchybar/rex.fifo"

# Opening the FIFO read-write never blocks, so this is a no-op without a
# watcher. AeroSpace may run it with /bin/bash 3.2: keep this part 3.2-safe.
if [[ ${1:-} == --poke ]]; then
  [[ -p $fifo ]] && echo focus 1<>"$fifo"
  exit 0
fi

if ((BASH_VERSINFO[0] < 4)); then
  echo "rex.sh: needs bash 4+ (fractional read -t)" >&2
  exit 1
fi

item=rex.session
branch_item=rex.branch
rex=com.superlogical.rex
tree_icon=$(printf '\363\260\220\205')
branch_icon=$(printf '\356\234\245')
sesh_glyph=$(printf '\363\260\230\254')  # in worktree session labels
session_lua="$HOME/.config/sketchybar/plugins/rex-session.lua"
session=""       # the session label shown
session_id=""    # its ID, to pick its events out of the stream
cwd=""           # the active tab's working directory
described=""     # the session and cwd describe last showed
args=()          # pending sketchybar arguments, sent in one call by flush

# Set title to the focused Rex window's title, else Rex's first window's;
# empty without one. rex_focused: 1 when a Rex window has focus.
rex_title() {
  local focused
  focused=$(aerospace list-windows --focused --format '%{app-bundle-id}|%{window-title}' 2>/dev/null)
  if [[ $focused == "$rex|"* ]]; then
    rex_focused=1 title=${focused#*|}
  else
    rex_focused=0
    title=$(aerospace list-windows --monitor all --app-bundle-id "$rex" --format '%{window-title}' 2>/dev/null)
    title=${title%%$'\n'*}
  fi
}

# Set session from a window title. A window without a session (Settings,
# say) keeps the last one.
show() {
  local title=$1
  if [[ -z $title ]]; then
    session=""
  elif [[ $title == *" - "* ]]; then
    session=${title##* - }
  fi
}

# Queue rex.session and rex.branch for $session and $cwd.
describe() {
  local name=${session%% "$sesh_glyph" *} out git_dir common branch glyph=$branch_icon repo
  name=${name##*/}
  if [[ -z $session ]]; then
    args+=(--set "$item" drawing=off --set "$branch_item" drawing=off)
    return
  fi
  if [[ -n $cwd ]] &&
    out=$(git -C "$cwd" rev-parse --path-format=absolute --git-dir --git-common-dir --abbrev-ref HEAD 2>/dev/null); then
    { read -r git_dir; read -r common; read -r branch; } <<<"$out"
    if [[ $git_dir != "$common" ]]; then
      # A linked worktree: name it after its repo, as the prompt does.
      repo=${common%/.git}
      name=${repo##*/}
      glyph=$tree_icon
    fi
    [[ $branch == HEAD ]] && branch=$(git -C "$cwd" rev-parse --short HEAD 2>/dev/null)
    args+=(--set "$branch_item" drawing=on icon="$branch" label="$glyph")
  else
    args+=(--set "$branch_item" drawing=off)
  fi
  args+=(--set "$item" drawing=on label="$name")
}

# Set session_id and cwd for $session.
locate() {
  local out=""
  [[ -n $session ]] && out=$(rex "do" -s "$session" "$session_lua" 2>/dev/null)
  if [[ $out == session:*$'\t'* ]]; then
    session_id=${out%%$'\t'*} cwd=${out#*$'\t'}
  else
    session_id="" cwd=""
  fi
}

# Queue every item for $session.
update() {
  locate
  if [[ $session$'\t'$cwd != "$described" ]]; then
    described=$session$'\t'$cwd
    describe
  fi
}

flush() {
  ((${#args[@]} == 0)) || sketchybar "${args[@]}"
  args=()
}

# Feed the FIFO "view <session id>" for each change to a session's windows.
# client_* events are noise, our own `rex do` calls among them.
events_start() {
  rex --autostart=false events --all --json 2>/dev/null |
    awk -F'"session_id":"' '
      /"type":"session_event"/ && !/"type":"client_(dis)?connected"/ {
        split($2, id, "\""); print "view " id[1]; fflush()
      }' >&3 &
  events_pid=$!
}

if [[ ${1:-} == --watch ]]; then
  # Tab items left by the older watcher that drew them.
  sketchybar --remove '/rex\.window\..*/' >/dev/null 2>&1
  mkdir -p "${fifo%/*}"
  [[ -p $fifo ]] || { rm -f "$fifo" && mkfifo "$fifo"; } || exit 1
  exec 3<>"$fifo"
  trap 'pkill -P $$' EXIT
  trap 'exit 0' TERM INT HUP
  events_start
  rex_title
  last=$title checked=$SECONDS polled=0
  show "$title"
  update
  flush
  while true; do
    changed=0 recheck=0 timeout=1 interval=1000000
    ((rex_focused)) && timeout=0.2 interval=200000
    if read -r -t "$timeout" msg <&3; then
      # Drain the burst a single change can cause, then act once.
      while :; do
        case $msg in
          "view $session_id") changed=1 ;;
          view\ *) ;;
          *) recheck=1 ;;
        esac
        read -r -t 0.01 msg <&3 || break
      done
    else
      recheck=1
    fi
    # A tab event can't change the session, so it skips the title check,
    # unless other sessions' events keep the read from timing out.
    now=${EPOCHREALTIME/./}
    ((now - polled >= interval)) && recheck=1
    # Every 5s: stop once SketchyBar or the item is gone, restart the event
    # stream if the Rex server went away, and re-set the items in case a
    # reload raced the last set or the branch changed.
    if ((SECONDS - checked >= 5)); then
      checked=$SECONDS
      sketchybar --query "$item" >/dev/null 2>&1 || exit 0
      kill -0 "$events_pid" 2>/dev/null || events_start
      last="(none)" described="(none)" recheck=1
    fi
    if ((recheck)); then
      polled=$now
      rex_title
    fi
    if [[ $title != "$last" ]]; then
      last=$title
      show "$title"
      update
    elif ((changed)); then
      update
    fi
    flush
  done
else
  rex_title
  show "$title"
  update
  flush
fi
