# latex-math

Claude Code mod: math in replies is readable in the terminal.

- Inline `$...$` / `\(...\)` becomes Unicode (`αᵢ ≤ ∑ₖ xₖ`).
- Display `$$...$$` / `\[...\]` is rendered with LaTeX (arev font, theme
  foreground colour, 1.8x text size) and drawn as an image; Unicode where
  images can't show. Cache: `~/.cache/claude-latex-math/`.
- Adds a "Math rendering" section to the system prompt, so sessions write
  math as LaTeX in the shapes above without being asked.
- Wide formulas are re-rendered smaller to fit the pane (down to 80%).

Needs `latex`, `dvipng`, `magick`, a kitty-graphics terminal (Ghostty), and
inside herdr `[experimental] kitty_graphics = true` plus
`CLAUDE_CODE_FORCE_TERMINAL_IMAGES=1` (herdr reports itself as libghostty, which
Claude Code doesn't recognise). Loaded via `CLAUDE_CODE_PLUGIN_DIRS` in `.zshrc`.

Terminal cell size (8x14 px) is hardcoded in `hooks/register.tsx`; change it
with the font or font size (`printf '\e[16t'` reports it).
