#!/usr/bin/env bash
# Rebuild this machine's software from the manifests, after setup.sh has
# linked the configs. Run as a regular user; sudo is used for pacman/yay and
# chsh asks for your password. Safe to re-run: every step skips what's done.
#
#   1. pacman + AUR packages       (pacman-explicit.txt, pacman-aur.txt)
#   2. zsh as the login shell
#   3. mise tools                  (~/.config/mise/config.toml)
#   4. uv, pipx and cargo tools    (uv-tools.txt, pipx-tools.txt, cargo-tools.txt)
#   5. systemd user timers/services tracked in the repo
#   6. GNOME settings              (dconf.ini)
#   7. omarchy settings, git themes, theme and font
#                                  (omarchy-state/, omarchy.txt)
#
# Right after the packages it also installs system/ (files outside $HOME,
# per-machine hardware fixes, extra groups), with sudo.
#
# --no-packages skips step 1 (e.g. to re-run the rest).
#
# Steps after the packages are best-effort: a failure is reported and the
# rest still runs. Refresh the manifests with update-manifest.sh (update-all
# does it for you).

set -euo pipefail

DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(dirname -- "$DIR")"
failed=()
packages=1
[[ ${1:-} == --no-packages ]] && packages=0

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$1"; }
warn() { printf '\033[1;31m!!! %s\033[0m\n' "$1"; failed+=("$1"); }
lines() { grep -vE '^\s*(#|$)' "$1" 2>/dev/null || true; }

# 1) Packages. Official repo packages first, skipping the AUR ones that also
#    show up in -Qqe; then the AUR ones, which need an AUR helper.
if ((packages)); then
step "packages"
mapfile -t official <"$DIR/pacman-explicit.txt"
mapfile -t aur <"$DIR/pacman-aur.txt"
official_only=()
for p in "${official[@]}"; do
  skip=0
  for a in "${aur[@]}"; do [[ "$p" == "$a" ]] && { skip=1; break; }; done
  ((skip)) || official_only+=("$p")
done

echo "installing ${#official_only[@]} official packages..."
sudo pacman -S --needed --noconfirm -- "${official_only[@]}"

# AUR builds that use cargo (e.g. elan-lean) need a toolchain, and rustup
# from the packages above ships none.
if command -v rustup >/dev/null && ! rustup default >/dev/null 2>&1; then
  rustup default stable || warn "rustup default stable failed"
fi

# AUR packages are built from source, so one can fail on its own (a moved
# download, say). Report it and go on with the rest of the restore.
if ((${#aur[@]} > 0)); then
  if ! command -v yay >/dev/null; then
    warn "yay not found; install an AUR helper, then re-run for: ${aur[*]}"
  else
    echo "installing ${#aur[@]} AUR packages..."
    yay -S --needed --noconfirm -- "${aur[@]}" ||
      warn "some AUR packages failed: $(comm -23 <(printf '%s\n' "${aur[@]}" | sort) <(pacman -Qq | sort) | tr '\n' ' ')"
  fi
fi
fi

# System files and groups (system/): copied with sudo, never symlinked.
step "system files"
SYS="$REPO/system"
board=$(cat /sys/class/dmi/id/board_name 2>/dev/null || true)
for root in "$SYS/all/files" ${board:+"$SYS/machine/$board/files"}; do
  [[ -d $root ]] || continue
  while IFS= read -r -d '' f; do
    dest=/${f#"$root"/}
    if cmp -s "$f" "$dest" 2>/dev/null; then echo "have $dest"; continue; fi
    sudo install -D -m 644 -- "$f" "$dest" && echo "installed $dest" || warn "install $dest failed"
  done < <(find "$root" -type f -print0)
done
[[ -n $board && -d $SYS/machine/$board ]] && echo "(machine-specific files for board $board; some need a reboot)"
while read -r group; do
  id -nG "$USER" | tr ' ' '\n' | grep -qxF -- "$group" && { echo "in group $group"; continue; }
  getent group "$group" >/dev/null || { warn "group $group does not exist (package missing?)"; continue; }
  sudo usermod -aG "$group" "$USER" && echo "added to $group (log in again)" || warn "usermod -aG $group failed"
done < <(lines "$SYS/groups.txt")

# 2) Login shell.
step "login shell"
zsh_path=$(command -v zsh || true)
current_shell=$(getent passwd "$USER" | cut -d: -f7)
if [[ -z $zsh_path ]]; then
  warn "zsh not installed"
elif [[ $current_shell == "$zsh_path" ]]; then
  echo "already $zsh_path"
else
  chsh -s "$zsh_path" || warn "chsh to $zsh_path failed"
fi

# 3) mise tools (herdr, node, opam, ...), from the linked global config.
step "mise tools"
if command -v mise >/dev/null; then
  mise install || warn "mise install failed"
else
  warn "mise not installed"
fi

# 4) Tools from other installers.
step "uv tools"
if command -v uv >/dev/null; then
  installed=$(uv tool list 2>/dev/null | awk '/^[^-]/ {print $1}')
  while read -r req; do
    grep -qxF -- "${req%%[*}" <<<"$installed" && { echo "have ${req%%[*}"; continue; }
    uv tool install -- "$req" || warn "uv tool install $req failed"
  done < <(lines "$DIR/uv-tools.txt")
else
  warn "uv not installed"
fi

step "pipx tools"
if command -v pipx >/dev/null; then
  have=$(pipx list --short 2>/dev/null | awk '{print $1}')
  while read -r pkg; do
    grep -qxF -- "$pkg" <<<"$have" && { echo "have $pkg"; continue; }
    pipx install -- "$pkg" || warn "pipx install $pkg failed"
  done < <(lines "$DIR/pipx-tools.txt")
elif [[ -s $DIR/pipx-tools.txt ]]; then
  warn "pipx not installed"
fi

step "cargo tools"
# rustup ships cargo but no toolchain; a fresh install needs one set first.
if command -v rustup >/dev/null && ! rustup default >/dev/null 2>&1; then
  rustup default stable || warn "rustup default stable failed"
fi
if command -v cargo >/dev/null; then
  have=$(cargo install --list | awk '/^[^ ].*:$/ {v = $2; sub(/^v/, "", v); sub(/:$/, "", v); print $1 "@" v}')
  while read -r crate; do
    grep -qxF -- "$crate" <<<"$have" && { echo "have $crate"; continue; }
    cargo install --locked -- "$crate" || warn "cargo install $crate failed"
  done < <(lines "$DIR/cargo-tools.txt")
  grep -E '^#' "$DIR/cargo-tools.txt" 2>/dev/null | sed 's/^# /note: /' || true
elif [[ -s $DIR/cargo-tools.txt ]]; then
  warn "cargo not installed"
fi

# 5) systemd user units the repo ships: every timer, and every service that
#    has an [Install] section and no timer of its own.
step "systemd user units"
mapfile -t units < <(
  find "$REPO"/*/home/.config/systemd/user -maxdepth 1 -type f \( -name '*.timer' -o -name '*.service' \) 2>/dev/null |
    while read -r f; do
      u=$(basename "$f")
      case $u in
        *.timer) echo "$u" ;;
        *.service) [[ -e ${f%.service}.timer ]] || ! grep -q '^\[Install\]' "$f" || echo "$u" ;;
      esac
    done | sort -u
)
if ((${#units[@]})); then
  systemctl --user daemon-reload
  systemctl --user enable --now "${units[@]}" || warn "enabling ${units[*]} failed"
  echo "enabled: ${units[*]}"
fi

# 6) GNOME/GTK settings.
if command -v dconf >/dev/null && [[ -s $DIR/dconf.ini ]]; then
  step "GNOME settings"
  dconf load / <"$DIR/dconf.ini" && echo "loaded $(grep -c = "$DIR/dconf.ini") settings" || warn "dconf load failed"
fi

# 7) omarchy settings, extra themes, then the look. The font first: setting
#    the theme regenerates the configs.
# omarchy's commands find their built-in themes through $OMARCHY_PATH, which
# only an omarchy desktop session sets; default it so a plain TTY works too.
export OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
if command -v omarchy >/dev/null && [[ -d $DIR/omarchy-state ]]; then
  step "omarchy settings"
  mkdir -p "$HOME/.local/state/omarchy"
  cp -a -- "$DIR/omarchy-state/." "$HOME/.local/state/omarchy/" &&
    echo "restored: $(cd "$DIR/omarchy-state" && find . -type f | sed 's|^\./||' | tr '\n' ' ')" || warn "omarchy settings copy failed"
fi
if command -v omarchy >/dev/null && [[ -f $DIR/omarchy.txt ]]; then
  step "omarchy themes, theme and font"
  while read -r url; do
    name=$(basename "$url" .git); name=${name#omarchy-}; name=${name%-theme}
    [[ -e $HOME/.config/omarchy/themes/$name ]] && { echo "have theme $name"; continue; }
    omarchy theme install "$url" || warn "theme install $url failed"
  done < <(sed -n 's/^theme-repo=//p' "$DIR/omarchy.txt")
  font=$(sed -n 's/^font=//p' "$DIR/omarchy.txt")
  theme=$(sed -n 's/^theme=//p' "$DIR/omarchy.txt")
  [[ -z $font ]] || [[ $(omarchy font current) == "$font" ]] || omarchy font set "$font" || warn "font set $font failed"
  [[ -z $theme ]] || [[ $(cat "$HOME/.local/state/omarchy/current/theme.name" 2>/dev/null) == "$theme" ]] ||
    omarchy theme set "$theme" || warn "theme set $theme failed"
  echo "theme=$theme font=$font"
fi

echo
if ((${#failed[@]})); then
  printf 'done, with problems:\n'
  printf '  - %s\n' "${failed[@]}"
  exit 1
fi
echo "done."
