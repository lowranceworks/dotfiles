#!/usr/bin/env sh

# Rex's active session on the left as in the starship prompt: its name in
# Green, then (for a git checkout) rex.branch's branch and worktree/branch
# glyph in Pink. rex.branch puts the branch in its icon and the glyph in its
# label, so the glyph sits after the branch. plugins/rex.sh --watch keeps them
# current; restart the watcher on every (re)load of the config.
sketchybar \
  --add item rex.session left \
  --set rex.session \
  icon.drawing=off \
  label.font="$FONT:Bold:13.0" \
  label.color=0xffa6e3a1 \
  label.padding_right=0 \
  drawing=off \
  click_script="open -b com.superlogical.rex" \
  \
  --add item rex.branch left \
  --set rex.branch \
  icon.font="$FONT:Bold:13.0" \
  icon.color=0xfff5c2e7 \
  icon.padding_left=6 \
  icon.padding_right=4 \
  label.font="Symbols Nerd Font Mono:Regular:15.0" \
  label.color=0xfff5c2e7 \
  label.padding_left=0 \
  drawing=off \
  click_script="open -b com.superlogical.rex"

# setsid: SketchyBar kills what the config starts in its process group.
pkill -f "$PLUGIN_DIR/rex.sh --watch"
perl -MPOSIX -e 'POSIX::setsid(); exec @ARGV' "$PLUGIN_DIR/rex.sh" --watch >/dev/null 2>&1 &
