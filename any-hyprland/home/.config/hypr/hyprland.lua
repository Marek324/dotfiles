-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/
--
-- Omarchy 4 loads THIS file (hyprland.lua), not hyprland.conf. Personal
-- overrides live in the hypr.* modules required below; they load after
-- Omarchy's defaults so upstream can improve defaults without touching them.

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Disable all Omarchy default bindings. Add your own in hypr/bindings.lua.
-- omarchy_default_bindings = false
--
-- Or disable only bindings for Omarchy's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- omarchy_preinstalled_bindings = false

-- Load Omarchy defaults.
require("default.hypr.omarchy")

-- Omarchy's envs.lua puts $OMARCHY_PATH/bin first on PATH for everything
-- Hyprland launches (binds, the shell, the menu), which shadows local
-- overrides such as ~/.local/bin/omarchy-capture-screenshot. Put ~/.local/bin
-- back in front of it.
do
  local home = os.getenv("HOME")
  local local_bin = home .. "/.local/bin"
  local omarchy_bin = (os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/bin"
  local entries = { local_bin, omarchy_bin }
  for entry in (os.getenv("PATH") or "/usr/local/bin:/usr/bin"):gmatch("[^:]+") do
    if entry ~= local_bin and entry ~= home .. "/.local/share/../bin" and entry ~= omarchy_bin then
      table.insert(entries, entry)
    end
  end
  hl.env("PATH", table.concat(entries, ":"))
end

-- Put your personal overrides in these files. They're loaded after Omarchy's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.workspaces")
require("hypr.qconsole")
require("hypr.looknfeel")
require("hypr.autostart")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Add any other personal Hyprland configuration below.
-- o.window("qemu", { workspace = "5" })
