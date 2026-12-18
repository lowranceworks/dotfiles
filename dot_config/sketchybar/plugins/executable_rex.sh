#!/bin/bash

# Keeps the rex.session item on Rex's active session, followed by one
# rex.window.<n> item per window (tab) in it. Rex titles its window
# "<tab title> - <session label>", e.g. "fish - lowranceworks/dotfiles", and
# has no event for switching sessions, so this watches the title: started by
# items/rex.sh as `rex.sh --watch`, it polls AeroSpace every 0.25s and sets
# the items only when something changes. The window list (rex-windows.lua)
# is re-read when the title changes and every second, to catch tabs opened,
# closed, or retitled in the background. Each window shows Rex's own tab
# icon for its program: rex-icon.swift renders the glyph from Rex.app in the
# item's text color, cached under ~/.cache/sketchybar/rex-icons. It exits once SketchyBar does
# (checked by querying the item; pgrep can fail mid-reload).
#
# Icons match the sesh picker (tmux/scripts/sesh-list.sh) and starship:
#   worktree session   nf-md-pine_tree   U+F0405, Mauve
#   repo session       nf-dev-git_branch U+E725,  Green
#   any other session  sesh's session icon U+F0633, Pink (sesh's magenta)
# Glyphs as UTF-8 bytes so the script stays ASCII.
item=rex.session
rex=com.superlogical.rex
tree_icon=$(printf '\363\260\220\205')
branch_icon=$(printf '\356\234\245')
session_icon=$(printf '\363\260\230\263')
mauve=0xffcba6f7
green=0xffa6e3a1
pink=0xfff5c2e7
text=0xffcdd6f4
grey=0xff9399b2
windows_lua="$HOME/.config/sketchybar/plugins/rex-windows.lua"
session=""       # the session label shown, for the window list
windows_shown=0  # how many rex.window.<n> items exist
last_windows="(none)"
icon_src="$HOME/.config/sketchybar/plugins/rex-icon.swift"
icon_bin="$HOME/.cache/sketchybar/rex-icon"
icons_dir="$HOME/.cache/sketchybar/rex-icons"
rex_glyphs=/Applications/Rex.app/Contents/Resources/SuperBlockIcons_SuperBlockIcons.bundle/Contents/Resources/Assets.car
glyph_names=""   # Rex's glyph names, newline-separated; empty: no icons
shopt -s nullglob

# The focused Rex window's title, else Rex's first window's; empty without one.
rex_title() {
  local focused
  focused=$(aerospace list-windows --focused --format '%{app-bundle-id}|%{window-title}' 2>/dev/null)
  if [[ $focused == "$rex|"* ]]; then
    printf '%s\n' "${focused#*|}"
  else
    aerospace list-windows --monitor all --app-bundle-id "$rex" --format '%{window-title}' 2>/dev/null | head -n1
  fi
}

# Set the item from a window title.
show() {
  local title=$1 label first rest icon color
  if [[ -z $title ]]; then
    session=""
    sketchybar --set "$item" drawing=off
    return
  fi
  # A window without a session (Settings, say): keep the last label.
  [[ $title == *" - "* ]] || return 0
  label=${title##* - }
  session=$label

  # Sesh names worktrees <repo>/<worktree> and checkouts <org>/<repo>[/sub].
  first=${label%%/*} rest=${label#*/} rest=${rest%%/*}
  icon=$session_icon color=$pink
  if [[ $label == */* ]]; then
    local worktrees=("$HOME"/Projects/*/"$first"__worktrees/"$rest")
    local repos=("$HOME"/Projects/*/"$rest"/.git)
    if ((${#worktrees[@]})); then
      icon=$tree_icon color=$mauve
    elif ((${#repos[@]})); then
      icon=$branch_icon color=$green
    fi
  fi
  sketchybar --set "$item" drawing=on label="$label" icon="$icon" icon.color="$color"
}

# Build rex-icon and list Rex's glyphs, again when either changes. Without
# swiftc or Rex, glyph_names stays empty and windows show no icon.
icons_init() {
  mkdir -p "$icons_dir"
  if [[ ! -x $icon_bin || $icon_src -nt $icon_bin ]]; then
    xcrun swiftc -O "$icon_src" -o "$icon_bin" >/dev/null 2>&1 || return
    rm -f "${icons_dir:?}"/*
  fi
  if [[ ! -s $icons_dir/names || $rex_glyphs -nt $icons_dir/names ]]; then
    rm -f "${icons_dir:?}"/*
    "$icon_bin" list >"$icons_dir/names" 2>/dev/null || return
  fi
  glyph_names=$'\n'$(<"$icons_dir/names")$'\n'
}

# The glyph Rex would show for a window's programs (best first), as an
# image in color RRGGBB; empty when there's none.
icon_for() {
  local color=$1 name glyph=""
  shift
  [[ -n $glyph_names ]] || return 0
  for name in "$@" terminal; do
    case $name in  # program names that differ from the glyph's
      nvim) name=neovim ;;
      vi) name=vim ;;
      claude-code) name=claude ;;
      kubectl) name=kube ;;
      lazygit | gitui | tig) name=git ;;
      tf | tofu) name=terraform ;;
      npm | npx) name=node ;;
      bunx) name=bun ;;
      uvx) name=uv ;;
      cargo | rustc) name=rust ;;
      python*) name=python ;;
    esac
    if [[ $glyph_names == *$'\n'"$name"$'\n'* ]]; then
      glyph=$name
      break
    fi
  done
  [[ -n $glyph ]] || return 0
  local png="$icons_dir/$glyph-$color.png"
  [[ -f $png ]] || "$icon_bin" render "$icons_dir" "$color" "$glyph" 2>/dev/null || return 0
  printf '%s\n' "$png"
}

# Make rex.window.<n> match the windows of $session: the active one
# highlighted like an AeroSpace space, the rest grey. Items are added and
# removed at the end so they stay in tab order after rex.session.
windows() {
  local list="" args=() n=0 i name active title apps color image prev=$item
  [[ -n $session ]] && list=$(rex "do" -s "$session" "$windows_lua" 2>/dev/null)
  [[ $list == "$last_windows" ]] && return
  last_windows=$list
  while IFS=$'\t' read -r active title apps; do
    [[ -n $active ]] || continue
    n=$((n + 1)) name=rex.window.$n
    if ((n > windows_shown)); then
      args+=(--add item "$name" left --move "$name" after "$prev"
        --set "$name" icon="" icon.width=16 icon.padding_left=6 icon.padding_right=2
        icon.background.drawing=on icon.background.image.scale=0.5
        label.font="SF Pro:Semibold:13.0"
        background.color=0x44ffffff background.corner_radius=5 background.height=20)
    fi
    if [[ $active == "*" ]]; then color=$text; else color=$grey; fi
    # shellcheck disable=SC2086 # apps: space-separated program names
    image=$(icon_for "${color#0xff}" $apps)
    args+=(--set "$name" label="$title" label.color="$color"
      icon.background.image="$image" icon.drawing="$([[ -n $image ]] && echo on || echo off)")
    if [[ $active == "*" ]]; then
      args+=(background.drawing=on)
    else
      args+=(background.drawing=off)
    fi
    prev=$name
  done <<<"$list"
  for ((i = n + 1; i <= windows_shown; i++)); do
    args+=(--remove "rex.window.$i")
  done
  windows_shown=$n
  ((${#args[@]} == 0)) || sketchybar "${args[@]}"
}

if [[ ${1:-} == --watch ]]; then
  # Items left by a watcher that died without a reload.
  sketchybar --remove '/rex\.window\..*/' >/dev/null 2>&1
  icons_init
  last="(none)" polls=0
  while true; do
    title=$(rex_title)
    # Every 5s (20 polls): stop once SketchyBar or the item is gone, and
    # re-set the item in case a reload raced the last set.
    if ((++polls % 20 == 0)); then
      sketchybar --query "$item" >/dev/null 2>&1 || exit 0
      last="(none)"
    fi
    if [[ $title != "$last" ]]; then
      last=$title
      show "$title"
      windows
    elif ((polls % 4 == 0)); then
      windows
    fi
    sleep 0.25
  done
else
  icons_init
  show "$(rex_title)"
  windows
fi
