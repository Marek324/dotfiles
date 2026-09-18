-- Live preview for Typst documents in the browser.
-- setup{} runs :TypstPreviewUpdate to fetch the tinymist/websocat binaries
-- into nvim's data dir on first use, so no system packages are required.
return {
  'chomosuke/typst-preview.nvim',
  ft = 'typst',
  version = '1.*',
  opts = {},
}
