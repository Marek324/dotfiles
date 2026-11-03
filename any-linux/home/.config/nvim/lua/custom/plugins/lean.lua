-- Lean 4: language server (`lake serve`, from the elan toolchain on PATH),
-- infoview and \alpha-style unicode input. The server isn't in Mason, so
-- lean.nvim starts it itself rather than going through mason-lspconfig.
-- lean.nvim has no setup() anymore and reads vim.g.lean_config instead, so
-- this sets it in `init` rather than using `opts` (which would call setup).
return {
  'Julian/lean.nvim',
  event = { 'BufReadPre *.lean', 'BufNewFile *.lean' },
  init = function()
    ---@type lean.Config
    vim.g.lean_config = {
      mappings = true,
      infoview = { orientation = 'vertical' },
    }
  end,
  config = function()
    -- lean.nvim only repositions the infoview when the tab has two windows,
    -- so moving another window to the far right (<C-w>L) leaves it in the
    -- middle. Put it back as the rightmost full-height column after any
    -- layout change, keeping the width it had.
    local function pin_infoview_right()
      local wins = vim.tbl_filter(function(win)
        return vim.api.nvim_win_get_config(win).relative == ''
      end, vim.api.nvim_tabpage_list_wins(0))
      if #wins < 2 then
        return
      end

      for _, win in ipairs(wins) do
        if vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win)):match '^lean://infoview' then
          local layout = vim.fn.winlayout()
          local last = layout[1] == 'row' and layout[2][#layout[2]]
          if last and last[1] == 'leaf' and last[2] == win then
            return
          end

          local width = vim.api.nvim_win_get_width(win)
          if width > vim.o.columns / 2 then
            width = math.floor(vim.o.columns / 3)
          end
          pcall(vim.api.nvim_win_call, win, function()
            vim.cmd.wincmd 'L'
          end)
          pcall(vim.api.nvim_win_set_width, win, width)
          return
        end
      end
    end

    -- <C-w>L and friends move windows without resizing them, so no Win*
    -- event fires; SafeState runs whenever nvim is idle, and the check above
    -- is only a layout lookup.
    vim.api.nvim_create_autocmd('SafeState', {
      group = vim.api.nvim_create_augroup('lean-infoview-right', {}),
      callback = pin_infoview_right,
    })
  end,
}
