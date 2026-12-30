#!/bin/bash

# Battery percentage from pmset, e.g. "-InternalBattery-0 ... 59%; discharging".
# The icon shows the charge level, or a bolt while on AC power.
BATT=$(pmset -g batt)
PCT=$(echo "$BATT" | grep -Eo '[0-9]+%' | head -1 | tr -d '%')

# No battery (a desktop Mac): hide the item.
if [ -z "$PCT" ]; then
  sketchybar --set "$NAME" drawing=off
  exit 0
fi

case $PCT in
  100 | 9[0-9]) ICON=󰁹 ;;
  8[0-9]) ICON=󰂂 ;;
  7[0-9]) ICON=󰂁 ;;
  6[0-9]) ICON=󰂀 ;;
  5[0-9]) ICON=󰁿 ;;
  4[0-9]) ICON=󰁾 ;;
  3[0-9]) ICON=󰁽 ;;
  2[0-9]) ICON=󰁼 ;;
  1[0-9]) ICON=󰁻 ;;
  *) ICON=󰁺 ;;
esac

if [ "$PCT" -gt 50 ]; then
  COLOR=0xffa6e3a1 # green
elif [ "$PCT" -gt 20 ]; then
  COLOR=0xfff9e2af # yellow
else
  COLOR=0xfff38ba8 # red
fi

if echo "$BATT" | grep -q "AC Power"; then
  ICON=󰂄
  COLOR=0xffa6e3a1 # green
fi

sketchybar --set "$NAME" drawing=on icon="$ICON" label="${PCT}%" label.color="$COLOR" icon.color="$COLOR"
