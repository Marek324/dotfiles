#!/usr/bin/env bash
# Refresh package manifests. Run after installing/removing packages
# so the repo reflects the current system state.

set -euo pipefail

DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

pacman -Qqe > "$DIR/pacman-explicit.txt"
pacman -Qqm > "$DIR/pacman-aur.txt"

echo "updated:"
wc -l "$DIR/pacman-explicit.txt" "$DIR/pacman-aur.txt"
