#!/bin/bash
# Waybar indicator: shows an icon when the red-glasses screen shader is active.
# Refreshed by red-glasses-toggle via SIGRTMIN+11.

SHADER="$HOME/.config/hypr/shaders/red-glasses.frag"
current=$(hyprctl getoption decoration:screen_shader -j 2>/dev/null | jq -r '.str // ""')

if [[ $current == "$SHADER" ]]; then
  echo '{"text": "󰈈", "tooltip": "Red glasses mode active", "class": "active"}'
else
  echo '{"text": ""}'
fi
