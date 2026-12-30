#!/usr/bin/env bash
# Full restore test, run as "tester" in the omarchy test VM after
# vm-omarchy-setup.sh: fresh clone, setup.sh omarchy, manifest/restore.sh with
# packages, then check each thing restore.sh promises against the manifests.
#
# usage: check-restore.sh <git source with branch "vmtest">
set -u
src=$1
fails=0
pass() { echo "PASS  $*"; }
fail() { echo "FAIL  $*"; fails=$((fails + 1)); }
info() { echo "INFO  $*"; }

export XDG_RUNTIME_DIR=/run/user/$(id -u)
export DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/bus
log=$HOME/.check-logs
mkdir -p "$log"

git clone -q -b vmtest "$src" "$HOME/dotfiles" || { fail "git clone"; echo "RESULT fails=$fails"; exit 1; }
M=$HOME/dotfiles/manifest
cd "$HOME/dotfiles" || exit 1

./setup.sh omarchy </dev/null >"$log/setup.log" 2>&1 &&
  pass "setup.sh omarchy: $(tail -1 "$log/setup.log")" || fail "setup.sh omarchy exit $?"

start=$(date +%s)
manifest/restore.sh </dev/null >"$log/restore.log" 2>&1
rc=$?
info "restore.sh took $(( ($(date +%s) - start) / 60 )) min, exit $rc"
if ((rc == 0)); then
  pass "restore.sh finished without problems"
else
  fail "restore.sh exit $rc; its problems and the errors in its log:"
  sed 's/\x1b\[[0-9;]*m//g' "$log/restore.log" | sed -n '/^done, with problems:/,$p' | sed 's/^/      /'
  # Each problem with the output that led up to it.
  sed 's/\x1b\[[0-9;]*m//g' "$log/restore.log" | grep -B8 '^!!! ' | grep -vE '^\s*$' | cut -c1-200 | sed 's/^/      /'
  # Failed AUR builds: what makepkg printed before giving up.
  sed 's/\x1b\[[0-9;]*m//g' "$log/restore.log" | grep -B20 '==> ERROR' | grep -vE '^\s*$' | cut -c1-200 | sed 's/^/      | /'
fi

# Packages: every explicit and AUR package in the manifest is installed.
missing=$(comm -23 <(sort -u "$M/pacman-explicit.txt" "$M/pacman-aur.txt") <(pacman -Qq | sort -u))
[[ -z $missing ]] && pass "all $(sort -u "$M/pacman-explicit.txt" "$M/pacman-aur.txt" | wc -l) manifest packages installed" ||
  fail "packages missing: $(tr '\n' ' ' <<<"$missing")"

# Login shell.
[[ $(getent passwd "$USER" | cut -d: -f7) == "$(command -v zsh)" ]] && pass "login shell is zsh" || fail "login shell is $(getent passwd "$USER" | cut -d: -f7)"

# Tools.
for req in $(grep -vE '^\s*(#|$)' "$M/uv-tools.txt"); do
  uv tool list 2>/dev/null | grep -q "^${req%%[*} " && pass "uv tool ${req%%[*}" || fail "uv tool ${req%%[*} missing"
done
for pkg in $(grep -vE '^\s*(#|$)' "$M/pipx-tools.txt"); do
  pipx list --short 2>/dev/null | grep -q "^$pkg " && pass "pipx $pkg" || fail "pipx $pkg missing"
done
for crate in $(grep -vE '^\s*(#|$)' "$M/cargo-tools.txt"); do
  cargo install --list 2>/dev/null | grep -q "^${crate%@*} v${crate#*@}:" && pass "cargo $crate" || fail "cargo $crate missing"
done
if command -v mise >/dev/null; then
  mise ls --missing 2>/dev/null | grep -q . && fail "mise tools missing: $(mise ls --missing | awk '{print $1}' | tr '\n' ' ')" || pass "mise tools installed"
fi

# Groups, system files (none for this VM's board), user timers.
while read -r g; do
  # The group database, not this session: new groups apply from the next login.
  id -nG "$USER" | tr ' ' '\n' | grep -qxF "$g" && pass "in group $g" || fail "not in group $g"
done < <(grep -vE '^\s*(#|$)' "$HOME/dotfiles/system/groups.txt")
board=$(cat /sys/class/dmi/id/board_name 2>/dev/null)
{ [[ -z $board ]] || [[ ! -d $HOME/dotfiles/system/machine/$board ]]; } && [[ ! -e /etc/modprobe.d/alsa-omen.conf ]] &&
  pass "no other machine's hardware fixes installed (board ${board:-unknown})" || fail "machine files on board $board"
for t in $(find "$HOME"/dotfiles/*/home/.config/systemd/user -name '*.timer' -printf '%f\n' 2>/dev/null); do
  systemctl --user is-enabled "$t" >/dev/null 2>&1 && pass "user timer $t enabled" || fail "user timer $t not enabled"
done

# GNOME settings: every key in dconf.ini reads back with its value.
bad=0
section=
while IFS= read -r line; do
  case $line in
    \[*\]) section=${line#[}; section=${section%]} ;;
    *=*) [[ $(dconf read "/$section/${line%%=*}") == "${line#*=}" ]] || bad=$((bad + 1)) ;;
  esac
done <"$M/dconf.ini"
((bad == 0)) && pass "all $(grep -c = "$M/dconf.ini") GNOME settings applied" || fail "$bad GNOME settings differ"

# omarchy settings, git themes, theme, font.
diff -rq "$M/omarchy-state" "$HOME/.local/state/omarchy" 2>/dev/null | grep -v '^Only in /home/tester/.local' | grep -q . &&
  fail "omarchy settings differ: $(diff -rq "$M/omarchy-state" "$HOME/.local/state/omarchy" | grep -v '^Only in /home/tester/.local' | head -3)" ||
  pass "omarchy settings restored"
while read -r url; do
  name=$(basename "$url" .git); name=${name#omarchy-}; name=${name%-theme}
  [[ -d $HOME/.config/omarchy/themes/$name ]] && pass "theme $name installed" || fail "theme $name missing"
done < <(sed -n 's/^theme-repo=//p' "$M/omarchy.txt")
want=$(sed -n 's/^theme=//p' "$M/omarchy.txt")
[[ $(cat "$HOME/.local/state/omarchy/current/theme.name" 2>/dev/null) == "$want" ]] && pass "theme is $want" || fail "theme is not $want"
want=$(sed -n 's/^font=//p' "$M/omarchy.txt")
[[ $(omarchy font current 2>/dev/null) == "$want" ]] && pass "font is $want" || fail "font is $(omarchy font current 2>&1 | head -1)"

echo "RESULT fails=$fails"
