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
    vim.g.lean_config = { mappings = true }
  end,
}
