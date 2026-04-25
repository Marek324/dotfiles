#!/usr/bin/env bash
# Reinstall packages from manifest on a fresh Arch system.
# Run as a regular user; will sudo for pacman/yay.

set -euo pipefail

DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# 1) Official repo packages — install whatever's missing.
mapfile -t official < "$DIR/pacman-explicit.txt"
# Filter out AUR pkgs that happen to also appear in -Qqe.
mapfile -t aur < "$DIR/pacman-aur.txt"
official_only=()
for p in "${official[@]}"; do
  skip=0
  for a in "${aur[@]}"; do [[ "$p" == "$a" ]] && { skip=1; break; }; done
  (( skip )) || official_only+=("$p")
done

echo "installing ${#official_only[@]} official packages..."
sudo pacman -S --needed --noconfirm -- "${official_only[@]}"

# 2) AUR packages — needs an AUR helper.
if (( ${#aur[@]} > 0 )); then
  if ! command -v yay >/dev/null; then
    echo "yay not found; install an AUR helper, then re-run." >&2
    exit 1
  fi
  echo "installing ${#aur[@]} AUR packages..."
  yay -S --needed --noconfirm -- "${aur[@]}"
fi

echo "done."
