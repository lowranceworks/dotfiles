#!/bin/bash

# Apple Silicon GPU utilization (no sudo needed)
PCT=$(ioreg -r -d 1 -w 0 -c IOAccelerator | grep -o '"Device Utilization %"=[0-9]*' | head -1 | cut -d= -f2)
PCT=${PCT:-0}

if [ "$PCT" -lt 50 ]; then
  COLOR=0xffa6e3a1 # green
elif [ "$PCT" -lt 85 ]; then
  COLOR=0xfff9e2af # yellow
else
  COLOR=0xfff38ba8 # red
fi

sketchybar --set "$NAME" label="${PCT}%" label.color="$COLOR" icon.color="$COLOR"
