#!/usr/bin/env sh

# Rex's active session ("<parent>/<repo>", the sesh name) on the left, with
# the sesh picker's worktree/branch/session icon. plugins/rex.sh --watch
# keeps it current; restart the watcher on every (re)load of the config.
sketchybar \
  --add item \
  rex.session left \
  \
  --set \
  rex.session \
  icon.font="Symbols Nerd Font Mono:Regular:15.0" \
  label.font="$FONT:Bold:13.0" \
  drawing=off \
  click_script="open -b com.superlogical.rex"

# setsid: SketchyBar kills what the config starts in its process group.
pkill -f "$PLUGIN_DIR/rex.sh --watch"
perl -MPOSIX -e 'POSIX::setsid(); exec @ARGV' "$PLUGIN_DIR/rex.sh" --watch >/dev/null 2>&1 &
