#!/bin/bash
# render.sh --fg            print the Omarchy theme's foreground hex (no #)
# render.sh <key> <fg> <scale> <cell_w> <cell_h> <zoom%>   LaTeX math on stdin
#   Renders display math to a PNG padded to whole terminal cells and prints
#   "<columns> <rows> <png path>". Results are cached by key.
set -euo pipefail
if [[ ${1:-} == --fg ]]; then
  c=$HOME/.local/state/omarchy/current/theme/colors.toml
  fg=$(omarchy-theme-color --file "$c" foreground 2>/dev/null || true)
  fg=${fg#\#}; echo "${fg:-c0c0c0}"; exit 0
fi
key=$1 fg=$2 s=$3 cw=$(($4 * $3)) ch=$(($5 * $3)) zoom=${6:-180}
dir=${XDG_CACHE_HOME:-$HOME/.cache}/claude-latex-math/$key
if [[ -s $dir/size && -s $dir/eq.png ]]; then echo "$(cat "$dir/size") $dir/eq.png"; exit 0; fi
mkdir -p "$dir"; cd "$dir"
{ printf '%s\n' '\documentclass[preview,border=1pt]{standalone}' \
    '\usepackage{amsmath,amssymb}' "${LATEX_MATH_FONT-\\usepackage{arev}}" \
    '\DeclareUnicodeCharacter{2713}{\checkmark}' '\DeclareUnicodeCharacter{2717}{\times}' \
    '\DeclareUnicodeCharacter{2192}{\to}' '\DeclareUnicodeCharacter{21D2}{\Rightarrow}' \
    '\DeclareUnicodeCharacter{21D4}{\Leftrightarrow}' '\DeclareUnicodeCharacter{2264}{\le}' \
    '\DeclareUnicodeCharacter{2265}{\ge}' '\DeclareUnicodeCharacter{2260}{\ne}' \
    '\DeclareUnicodeCharacter{2208}{\in}' '\DeclareUnicodeCharacter{00D7}{\times}' \
    '\DeclareUnicodeCharacter{2212}{-}' '\DeclareUnicodeCharacter{2026}{\ldots}' \
    '\DeclareUnicodeCharacter{22C5}{\cdot}' '\DeclareUnicodeCharacter{221E}{\infty}' \
    '\begin{document}' \
    '\hbox{$\displaystyle'
  cat; printf ' $}\n\\end{document}\n'; } > eq.tex
latex -interaction=nonstopmode -halt-on-error eq.tex >/dev/null
dvipng -q -T tight -bg White -fg Black -D $((4 * 96 * s * zoom / 100)) -o big.png eq.dvi >/dev/null
magick big.png -filter Lanczos -resize 25% raw.png
read -r w h < <(magick identify -format '%w %h\n' raw.png)
cols=$(((w + cw - 1) / cw)) rows=$(((h + ch - 1) / ch))
magick raw.png -colorspace gray -negate -background "#$fg" -alpha shape -background none -gravity west -extent $((cols * cw))x$((rows * ch)) PNG32:eq.png
rm -f eq.aux eq.log eq.dvi raw.png big.png
echo "$cols $rows" > size
echo "$cols $rows $dir/eq.png"
