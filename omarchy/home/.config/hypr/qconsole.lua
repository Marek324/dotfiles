-- The Quake console (SUPER + grave) opens the "agents" herdr session, the
-- persistent agent workspace, instead of omarchy's default agent. SUPER + RETURN
-- attaches the default herdr session (ghostty runs herdr as its command), so
-- agentic work lives in the console and normal work in windows. SUPER + ALT +
-- RETURN is a plain zsh terminal.
--
-- Omarchy seeds the console with `omarchy-agent --pick` when it is created
-- empty (default/hypr/qconsole.lua), which opens the agents dropdown while no
-- default agent is set. hyprland.lua loads that module without its seeding
-- handler, so herdr is the only thing that opens. The exec has to pin the
-- workspace itself, as omarchy's does.

local CONSOLE = "special:qconsole"

-- Float centered over most of the screen instead of omarchy's tiled half-height
-- panel. Applied when the window opens, so resizing it by hand still works.
local PLACEMENT = {
  workspace = CONSOLE .. " silent",
  float = true,
  size = "(monitor_w*0.9) (monitor_h*0.88)",
  center = true,
}

hl.on("workspace.created", function(ws)
  if ws and ws.name == CONSOLE and ws.is_empty then
    hl.exec_cmd("omarchy-launch-terminal herdr --session agents", PLACEMENT)
  end
end)
