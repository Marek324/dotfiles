-- Personal keybinding overrides, ported from the old bindings.conf during the
-- omarchy 3->4 migration. Omarchy 4 defaults load first (see hyprland.lua);
-- everything here overrides or extends them.
--
-- Inspect the full merged set with:  omarchy-menu keybindings --print

-- ─────────────────────────────────────────────────────────────────────────
-- Vim-style window focus (H/J/K/L). Replaces Omarchy's SUPER+J / SUPER+K /
-- SUPER+L defaults, which are re-homed / covered below.
-- ─────────────────────────────────────────────────────────────────────────
hl.unbind("SUPER + J") -- was: Toggle window split  -> re-homed to SUPER+ALT+J
hl.unbind("SUPER + K") -- was: Keybindings menu      -> covered by SUPER+/ cheatsheet
hl.unbind("SUPER + L") -- was: Toggle workspace layout -> re-homed to SUPER+ALT+L
o.bind("SUPER + H", "Focus left", hl.dsp.focus({ direction = "l" }))
o.bind("SUPER + J", "Focus down", hl.dsp.focus({ direction = "d" }))
o.bind("SUPER + K", "Focus up", hl.dsp.focus({ direction = "u" }))
o.bind("SUPER + L", "Focus right", hl.dsp.focus({ direction = "r" }))

-- Swap the focused window (SUPER+SHIFT+H/J/K/L). Omarchy uses arrows for this.
o.bind("SUPER + SHIFT + H", "Swap window left", hl.dsp.window.swap({ direction = "l" }))
o.bind("SUPER + SHIFT + J", "Swap window down", hl.dsp.window.swap({ direction = "d" }))
o.bind("SUPER + SHIFT + K", "Swap window up", hl.dsp.window.swap({ direction = "u" }))
o.bind("SUPER + SHIFT + L", "Swap window right", hl.dsp.window.swap({ direction = "r" }))

-- Re-homed Omarchy defaults displaced by the focus binds above.
o.bind("SUPER + ALT + J", "Toggle window split", hl.dsp.layout("togglesplit"))
o.bind("SUPER + ALT + L", "Toggle workspace layout", "omarchy-hyprland-workspace-layout-toggle")

-- ─────────────────────────────────────────────────────────────────────────
-- Terminals: keep a plain (no-herdr) terminal on SUPER+ALT+RETURN, which is
-- Omarchy's Tmux slot. Re-home Omarchy's Tmux terminal to SUPER+SHIFT+ALT+RETURN.
-- ─────────────────────────────────────────────────────────────────────────
hl.unbind("SUPER + ALT + RETURN") -- was: Tmux
o.bind("SUPER + ALT + RETURN", "Terminal (no herdr)",
  o.launch('ghostty --working-directory="$(omarchy-cmd-terminal-cwd)" -e /usr/bin/zsh'))
o.bind("SUPER + SHIFT + ALT + RETURN", "Terminal (tmux)", { omarchy = "terminal-tmux" })

-- SUPER+RETURN already attaches the default herdr session (ghostty's command),
-- so Omarchy's Herdr bind is free: open the "agents" session, the one the
-- Quake console shows (see qconsole.lua), in a regular full-size window.
o.rebind("SUPER + CTRL + RETURN", "Herdr agents", "omarchy-launch-terminal herdr --session agents")

-- ─────────────────────────────────────────────────────────────────────────
-- Menus on the slash keys. Omarchy uses SUPER+/ = scaling up and
-- SUPER+ALT+/ = scaling down; both are still reachable from the scaling menu.
-- ─────────────────────────────────────────────────────────────────────────
hl.unbind("SUPER + SLASH") -- was: Monitor scaling up
hl.unbind("SUPER + ALT + SLASH") -- was: Monitor scaling down
o.bind("SUPER + SLASH", "Cheatsheet menu", "cheatsheet")
o.bind("SUPER + ALT + SLASH", "Monitor scaling menu", "omarchy-menu-scaling")

-- ─────────────────────────────────────────────────────────────────────────
-- Personal app / webapp overrides.
-- ─────────────────────────────────────────────────────────────────────────
hl.unbind("SUPER + SHIFT + C") -- Omarchy default opens the Hey calendar
o.bind("SUPER + SHIFT + C", "Calendar", { webapp = "https://calendar.notion.so/week" })
o.bind("SUPER + SHIFT + R", "Resources", { tui = "btop" })

-- Swap Omarchy's Music (SHIFT+M) and Google Maps (SHIFT+S) so the letters match:
-- M = Maps, S = Spotify.
hl.unbind("SUPER + SHIFT + M")
hl.unbind("SUPER + SHIFT + S")
o.bind("SUPER + SHIFT + M", "Google Maps", { webapp = "https://maps.google.com/", focus = true })
o.bind("SUPER + SHIFT + S", "Spotify", { omarchy = "spotify" })

-- Claude.
o.bind("CTRL + ALT + SPACE", "Claude quick entry", "claude-quick")
o.bind("CTRL + ALT + C", "Claude Code in zoxide dir", "claude-code-pick")

-- Light/dark theme toggle (omarchy 4 uses colors.toml `mode`, not light.mode).
-- Takes over omarchy's Activity (btop) bind; btop lives on SUPER+SHIFT+R.
o.rebind("SUPER + SHIFT + T", "Toggle light/dark theme",
  "bash -c '[[ $(omarchy-theme-color --file ~/.local/state/omarchy/current/theme/colors.toml mode) == light ]] && omarchy-theme-set catppuccin || omarchy-theme-set catppuccin-latte'")

-- Red-glasses screen shader toggle. On omarchy 3 this was a waybar click; the
-- bar is gone on v4, so it lives on a keybind now.
o.bind("SUPER + ALT + N", "Toggle red glasses", "red-glasses-toggle")

-- ─────────────────────────────────────────────────────────────────────────
-- Top-bar dropdown panels (omarchy 4 Quickshell). Toggle via the shell IPC,
-- mirroring Omarchy's own panel binds (e.g. SUPER+CTRL+V clipboard,
-- SUPER+CTRL+E emojis). List targets/methods: qs ipc -p "$OMARCHY_PATH/shell" show
-- ─────────────────────────────────────────────────────────────────────────
o.bind("SUPER + ALT + C", "Calendar / clock dropdown", "omarchy-shell shell toggle omarchy.clock")
o.bind("SUPER + ALT + W", "Weather dropdown", "omarchy-shell shell toggle omarchy.weather")
o.bind("SUPER + ALT + A", "Audio dropdown", "omarchy-shell shell toggle omarchy.audio")
o.bind("SUPER + ALT + B", "Bluetooth dropdown", "omarchy-shell shell toggle omarchy.bluetooth")
o.bind("SUPER + ALT + I", "Network dropdown", "omarchy-shell shell toggle omarchy.network")
o.bind("SUPER + ALT + P", "Power dropdown", "omarchy-shell shell toggle omarchy.power")
o.bind("SUPER + ALT + D", "Display dropdown", "omarchy-shell shell toggle omarchy.monitor")
o.bind("SUPER + ALT + U", "Agents dropdown (usage/limits)", "omarchy-shell shell toggle omarchy.agents")
o.bind("SUPER + ALT + R", "Resources dropdown", "omarchy-shell shell toggle marek.resources")
-- Takes over omarchy's "Move window to scratchpad" (SUPER+ALT+S).
o.rebind("SUPER + ALT + S", "Spotify dropdown", "omarchy-shell shell toggle marek.spotify")

-- Hide or show Omarchy's floating-window title bar for the focused app
-- (no-titlebar.list, read by titlebars.lua). A key, not a bar button, so it
-- also brings the bar back once it is hidden.
o.bind("SUPER + ALT + T", "Toggle title bar for this app", "hypr-titlebar-toggle")

-- ─────────────────────────────────────────────────────────────────────────
-- Resize submap: SUPER+R, then H/J/K/L to resize; Esc/Enter to exit.
-- ─────────────────────────────────────────────────────────────────────────
hl.unbind("SUPER + R")
o.bind("SUPER + R", "Resize mode", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
  o.bind("H", "Resize left", hl.dsp.window.resize({ x = -40, y = 0, relative = true }), { repeating = true })
  o.bind("J", "Resize down", hl.dsp.window.resize({ x = 0, y = 40, relative = true }), { repeating = true })
  o.bind("K", "Resize up", hl.dsp.window.resize({ x = 0, y = -40, relative = true }), { repeating = true })
  o.bind("L", "Resize right", hl.dsp.window.resize({ x = 40, y = 0, relative = true }), { repeating = true })
  o.bind("escape", "Exit resize", hl.dsp.submap("reset"))
  o.bind("return", "Exit resize", hl.dsp.submap("reset"))
end)
