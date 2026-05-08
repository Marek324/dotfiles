# Overwrite parts of the omarchy-menu with user-specific submenus.
# See $OMARCHY_PATH/bin/omarchy-menu for functions that can be overwritten.
#
# WARNING: Overwritten functions will obviously not be updated when Omarchy changes.
# If upstream adds a new entry to a menu we override here, mirror it in.

# Add "Red Glasses" toggle (screen-shader pre-distortion for red-tinted lenses).
# Reachable via SUPER+CTRL+O → Red Glasses.
show_toggle_menu() {
  local options="󱄄  Screensaver\n󰔎  Nightlight\n󰈈  Red Glasses\n󱫖  Idle Lock\n󰍜  Top Bar\n󱂬  Workspace Layout\n  Window Gaps\n  1-Window Ratio\n󰍹  Monitor Scaling\n"

  case $(menu "Toggle" "$options") in
  *Screensaver*) omarchy-toggle-screensaver ;;
  *Nightlight*) omarchy-toggle-nightlight ;;
  *Glasses*) red-glasses-toggle ;;
  *Idle*) omarchy-toggle-idle ;;
  *Bar*) omarchy-toggle-waybar ;;
  *Layout*) omarchy-hyprland-workspace-layout-toggle ;;
  *Ratio*) omarchy-hyprland-window-single-square-aspect-toggle ;;
  *Gaps*) omarchy-hyprland-window-gaps-toggle ;;
  *Scaling*) omarchy-hyprland-monitor-scaling-cycle ;;
  *) back_to show_trigger_menu ;;
  esac
}
