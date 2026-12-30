#!/usr/bin/env bash
# Dotfiles profile test: clone the repo into a fresh $HOME, run setup.sh for
# one profile and check the result. Run as a normal user whose $HOME is empty
# (a VM user, or HOME=<empty dir>). Called by test/run.sh.
#
# usage: check.sh <git source: path or bundle> <any-linux|hyprland|omarchy>
# The source must have a branch "vmtest" (run.sh bundles the working tree so).
# Prints PASS/FAIL/INFO lines and ends with "RESULT fails=<n>".
set -u
src=$1 profile=$2
log=$HOME/.check-logs
mkdir -p "$log"
fails=0
pass() { echo "PASS  $*"; }
fail() { echo "FAIL  $*"; fails=$((fails + 1)); }
info() { echo "INFO  $*"; }

info "host: $(. /etc/os-release && echo "$PRETTY_NAME") | profile=$profile | user=$(id -un)"

git clone -q -b vmtest "$src" "$HOME/dotfiles" || { fail "git clone"; echo "RESULT fails=1"; exit 1; }
cd "$HOME/dotfiles" || exit 1
info "commit $(git log --oneline -1)"

[[ -f external/oh-my-zsh/oh-my-zsh.sh ]] && pass "oh-my-zsh is inlined in the clone" || fail "external/oh-my-zsh missing"
[[ ! -e .gitmodules ]] && pass "no .gitmodules" || fail ".gitmodules present"

if ./setup.sh "$profile" </dev/null >"$log/setup1.log" 2>&1; then
  pass "setup.sh $profile exits 0: $(tail -1 "$log/setup1.log")"
else
  fail "setup.sh $profile exit $?"; tail -15 "$log/setup1.log" | sed 's/^/      /'
fi

for rel in .zshrc .oh-my-zsh/oh-my-zsh.sh; do
  [[ -e $HOME/$rel ]] && pass "~/$rel resolves" || fail "~/$rel missing or dangling"
done
if [[ $profile == omarchy ]]; then
  [[ -e $HOME/.local/bin/update-all ]] && pass "~/.local/bin/update-all resolves" || fail "update-all missing"
fi
if [[ $profile == hyprland ]]; then
  for rel in .config/hypr/hyprsunset.conf .config/hypr/xdph.conf .local/bin/red-glasses-toggle; do
    [[ -e $HOME/$rel ]] && pass "~/$rel resolves" || fail "~/$rel missing"
  done
  [[ ! -e $HOME/.config/hypr/hyprland.lua ]] && pass "no omarchy-only hyprland.lua linked" || fail "hyprland.lua linked by the hyprland profile"
fi
if [[ $profile == omarchy ]]; then
  [[ -e $HOME/.config/hypr/hyprland.lua ]] && pass "~/.config/hypr/hyprland.lua resolves" || fail "hyprland.lua missing"
fi

if [[ $profile == omarchy ]] && command -v Hyprland >/dev/null; then
  info "Hyprland $(Hyprland --version 2>/dev/null | head -1 | cut -c1-60)"
  export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-$(mktemp -d)}; chmod 700 "$XDG_RUNTIME_DIR"
  vout=$(timeout 90 Hyprland --verify-config -c "$HOME/.config/hypr/hyprland.lua" 2>&1)
  vrc=$?
  if [[ $vrc -eq 0 ]] && ! grep -qiE 'error|fail' <<<"$vout"; then
    pass "Hyprland --verify-config accepts hyprland.lua"
  else
    fail "Hyprland --verify-config (exit $vrc):"; grep -iE 'error|fail|not found|nil|attempt' <<<"$vout" | head -15 | cut -c1-200 | sed 's/^/      /'
  fi
fi

dangling=$(find "$HOME" -path "$HOME/dotfiles" -prune -o -xtype l -print 2>/dev/null)
[[ -z $dangling ]] && pass "no dangling symlinks in ~" || { fail "dangling symlinks:"; echo "$dangling" | sed "s|$HOME|~|; s/^/      /"; }

# Interactive zsh with a clean environment, like a new login.
if command -v zsh >/dev/null; then
  out=$(env -i HOME="$HOME" USER="$(id -un)" PATH=/usr/local/bin:/usr/bin:/bin TERM=xterm-256color \
    timeout 60 zsh -ic 'echo ZSH_OK; echo "omz=${ZSH:-unset}"' </dev/null 2>"$log/zsh.err")
  if grep -q ZSH_OK <<<"$out"; then
    pass "zsh -i starts ($(grep omz= <<<"$out"))"
  else
    fail "zsh -i did not finish"
  fi
  if [[ -s $log/zsh.err ]]; then
    info "zsh stderr (first 12 lines):"; head -12 "$log/zsh.err" | sed 's/^/      /'
  fi
else
  fail "zsh not installed"
fi

# Idempotence: a second run must link nothing new and back nothing up.
before=$(find "$HOME" -path "$HOME/dotfiles" -prune -o -name '*.pre-dotfiles.*' -print 2>/dev/null)
[[ -n $before ]] && { info "first run backed up existing files:"; echo "$before" | sed "s|$HOME|~|; s/^/      /"; }
./setup.sh "$profile" </dev/null >"$log/setup2.log" 2>&1
second=$(tail -1 "$log/setup2.log")
if grep -q 'linked=0 .*backed_up=0' <<<"$second"; then pass "second run is a no-op: $second"; else fail "second run changed things: $second"; fi
after=$(find "$HOME" -path "$HOME/dotfiles" -prune -o -name '*.pre-dotfiles.*' -print 2>/dev/null)
[[ $after == "$before" ]] && pass "second run made no backups" || { fail "second run made backups:"; comm -13 <(echo "$before") <(echo "$after") | sed 's/^/      /'; }

# Portability scan: distro-specific commands (pacman, yay, paru, omarchy-*).
# any-hyprland must have none: it is meant for any distro running Hyprland.
# any-linux has a few known, harmless ones (see CLAUDE.md), listed per file.
scan() {
  grep -rnIE '(^|[^a-z-])(pacman|yay|paru|omarchy-[a-z-]+)([^a-z-]|$)' "$1" \
    --exclude-dir=nvim --exclude-dir=skills --exclude-dir=mods --exclude='*.md' 2>/dev/null |
    grep -vE ':[0-9]+:\s*(#|--|//)' || true
}
if [[ $profile != omarchy ]]; then
  hits=$(scan any-linux)
  info "distro-specific lines in any-linux: $(grep -c . <<<"$hits")"
  [[ -n $hits ]] && cut -d: -f1 <<<"$hits" | sort | uniq -c | sed 's/^/      /'
fi
if [[ $profile == hyprland ]]; then
  hits=$(scan any-hyprland)
  if [[ -z $hits ]]; then pass "any-hyprland calls no distro-specific commands"
  else fail "any-hyprland calls distro-specific commands:"; cut -c1-150 <<<"$hits" | sed 's/^/      /'; fi
fi

echo "RESULT fails=$fails"
