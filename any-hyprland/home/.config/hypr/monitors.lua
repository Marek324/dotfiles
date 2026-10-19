-- Personal monitor + scale overrides.
-- Ported from the old monitors.conf + hyprland.conf during the omarchy 3->4
-- migration. See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- List monitors + supported modes with: hyprctl monitors all

-- This machine runs 1x (not Omarchy's default HiDPI 2x).
hl.env("GDK_SCALE", "1")

-- Fallback for any output not listed explicitly below.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- Explicit dual-monitor layout: laptop screen on the left, HDMI to its right, top edges aligned.
hl.monitor({ output = "eDP-1", mode = "1920x1080@60.06", position = "0x0", scale = 1 })
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@60.00", position = "1920x0", scale = 1 })
