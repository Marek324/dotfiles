-- Skip Omarchy's floating-window title bar for the apps in no-titlebar.list,
-- the same way Omarchy skips it for Chromium browsers. SUPER+ALT+T edits the
-- list and reloads (~/.local/bin/hypr-titlebar-toggle).

local file = io.open(os.getenv("HOME") .. "/.config/hypr/no-titlebar.list", "r")
if not file then
  return
end

for line in file:lines() do
  local class = line:gsub("#.*", ""):match("^%s*(.-)%s*$")
  if class ~= "" then
    -- Classes like com.mitchellh.ghostty are matched literally, not as regexes.
    local literal = class:gsub("[%^%$%(%)%.%[%]%*%+%-%?%{%}|\\]", "\\%0")
    hl.window_rule({ match = { class = "^" .. literal .. "$" }, ["hyprbars:no_bar"] = true })
  end
end
file:close()
