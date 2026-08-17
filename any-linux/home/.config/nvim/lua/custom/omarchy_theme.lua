-- Follow omarchy's active theme (~/.local/state/omarchy/current/theme).
--
-- Each theme ships a neovim.lua of the form
--   { { "<owner>/<repo>", ... }, { "LazyVim/LazyVim", opts = { colorscheme = "..." } } }
-- omarchy expects a LazyVim distribution to import that file. Kickstart isn't
-- LazyVim, so we read those files ourselves: collect every theme's plugin
-- spec into the lazy.nvim plugin list (lazy = true), and on demand load just
-- the active theme's plugin and `:colorscheme` it.

local M = {}

local function read_spec(file)
  if vim.fn.filereadable(file) ~= 1 then
    return nil
  end
  local ok, spec = pcall(dofile, file)
  if ok and type(spec) == 'table' then
    return spec
  end
end

local function plugin_entries(theme_spec)
  local out = {}
  for _, entry in ipairs(theme_spec) do
    if entry[1] and entry[1] ~= 'LazyVim/LazyVim' then
      out[#out + 1] = entry
    end
  end
  return out
end

local function colorscheme_of(theme_spec)
  for _, entry in ipairs(theme_spec) do
    if entry[1] == 'LazyVim/LazyVim' and entry.opts and entry.opts.colorscheme then
      return entry.opts.colorscheme
    end
  end
end

local function plugin_name(p)
  if p.name then
    return p.name
  end
  return ((p[1]:match '[^/]+$') or p[1]):gsub('%.git$', '')
end

local function theme_dirs()
  local out = {}
  for _, base in ipairs {
    vim.fn.expand '~/.local/share/omarchy/themes',
    vim.fn.expand '~/.config/omarchy/themes',
  } do
    if vim.fn.isdirectory(base) == 1 then
      for _, name in ipairs(vim.fn.readdir(base)) do
        out[#out + 1] = base .. '/' .. name
      end
    end
  end
  return out
end

-- Plugin specs from every available omarchy theme (deduped by repo).
function M.specs()
  local seen, all = {}, {}
  for _, dir in ipairs(theme_dirs()) do
    local spec = read_spec(dir .. '/neovim.lua')
    if spec then
      for _, p in ipairs(plugin_entries(spec)) do
        if not seen[p[1]] then
          seen[p[1]] = true
          local copy = vim.deepcopy(p)
          copy.lazy = true
          all[#all + 1] = copy
        end
      end
    end
  end
  return all
end

local function active_spec_file()
  return vim.fn.expand '~/.local/state/omarchy/current/theme/neovim.lua'
end

-- Quattro dropped the light.mode marker; light/dark now lives in colors.toml
-- as `mode = "light"|"dark"`. Read it directly (missing/empty → dark).
local function theme_is_light()
  local colors = vim.fn.expand '~/.local/state/omarchy/current/theme/colors.toml'
  local ok, lines = pcall(vim.fn.readfile, colors)
  if not ok then
    return false
  end
  for _, line in ipairs(lines) do
    local m = line:match '^%s*mode%s*=%s*"(%a+)"'
    if m then
      return m == 'light'
    end
  end
  return false
end

function M.apply()
  local spec = read_spec(active_spec_file())
  if not spec then
    return
  end
  local scheme = colorscheme_of(spec)
  if not scheme then
    return
  end

  local ok, lazy = pcall(require, 'lazy')
  if ok then
    for _, p in ipairs(plugin_entries(spec)) do
      pcall(lazy.load, { plugins = { plugin_name(p) } })
    end
  end

  local light = theme_is_light()
  vim.opt.background = light and 'light' or 'dark'

  pcall(vim.cmd.colorscheme, scheme)
end

local watcher

local function start_watch()
  watcher = (vim.uv or vim.loop).new_fs_event()
  if not watcher then
    return
  end
  local target = vim.fn.expand '~/.local/state/omarchy/current/theme.name'
  watcher:start(
    target,
    {},
    vim.schedule_wrap(function()
      -- omarchy-theme-set does mv/rename, which can break the watch. Rearm.
      if watcher then
        watcher:stop()
      end
      watcher = nil
      M.apply()
      start_watch()
    end)
  )
end

function M.watch()
  if not watcher then
    start_watch()
  end
end

return M
