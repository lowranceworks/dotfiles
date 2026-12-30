#!/usr/bin/env sh

# Battery charge, next to the clock. plugins/battery.sh refreshes it every
# 2 minutes, and at once when the charger is plugged in or out, or on wake.
sketchybar \
  --add item \
  battery right \
  --set \
  battery icon=󰁹 \
  icon.font="$FONT:Bold:16.0" \
  icon.padding_left=5 \
  icon.padding_right=5 \
  label.font="$FONT:Semibold:11.0" \
  label.padding_left=5 \
  label.padding_right=5 \
  background.color=$TRANSPARENT \
  background.height=26 \
  background.corner_radius=11 \
  update_freq=120 \
  script="$PLUGIN_DIR/battery.sh" \
  --subscribe battery power_source_change system_woke
