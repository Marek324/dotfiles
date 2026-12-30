-- Global workspaces: SUPER+3 is the same workspace 3 whichever monitor has
-- focus, and it lands on whichever monitor shows it, as before omarchy 4.
--
-- Omarchy 4 gives every monitor its own 1-10 (default/hypr/monitor-workspaces.lua):
-- the laptop panel owns ids 1-10, the next monitor 11-20, and it renumbers
-- workspaces into those blocks on every monitor or config change. This file
-- turns that off and goes back to Hyprland's own global numbering.

local ws = o.workspaces

-- Stop renumbering workspaces into per-monitor blocks. Omarchy's monitor and
-- config-reload hooks call this through the table, so they pick up the no-op.
ws.reconcile = function() end

-- The bar clicks dispatch `o.workspaces.focus(slot, monitor)`; make that a
-- plain global focus instead of pulling the workspace onto that monitor.
ws.workspace_id = function(_, slot) return slot end
ws.focus = function(slot)
  return function()
    hl.dispatch(hl.dsp.focus({ workspace = tostring(slot) }))
  end
end

-- The bar reads each monitor's block from this file. Without it every bar
-- falls back to block 0, i.e. the shared workspaces 1-10.
os.remove((os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state"))
  .. "/omarchy/monitor-workspaces")

for workspace = 1, 10 do
  local key = "code:" .. tostring(workspace + 9)
  local id = tostring(workspace)
  o.rebind("SUPER + " .. key, "Switch to workspace " .. workspace,
    hl.dsp.focus({ workspace = id }))
  o.rebind("SUPER + SHIFT + " .. key, "Move window to workspace " .. workspace,
    hl.dsp.window.move({ workspace = id, follow = true }))
  o.rebind("SUPER + SHIFT + ALT + " .. key, "Move window silently to workspace " .. workspace,
    hl.dsp.window.move({ workspace = id, follow = false }))
end

-- Omarchy's versions renumber the moved workspace into the target's block.
for dir, name in pairs({ LEFT = "l", RIGHT = "r", UP = "u", DOWN = "d" }) do
  o.rebind("SUPER + SHIFT + ALT + " .. dir, "Move workspace to " .. name .. " monitor", function()
    local target = hl.get_monitor(name)
    if target then
      hl.dispatch(hl.dsp.workspace.move({ monitor = target.name }))
    end
  end)
end
