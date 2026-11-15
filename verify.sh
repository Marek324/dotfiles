#!/usr/bin/env bash
# verify.sh — detect drift between repo state and live $HOME.
#
# Useful after operations that may rewrite tracked files in place (e.g.
# `omarchy-update` migrations which use `sed -i`, breaking symlinks
# because GNU sed renames a temp file over the target).
#
#   ./verify.sh                # check all installed profiles, report
#   ./verify.sh --fix          # auto-repair drift (see policy below)
#   ./verify.sh <profile>      # check a specific cumulative layer
#
# Drift classes and --fix behavior:
#   MISSING (file absent at $HOME/<rel>)          → restore symlink from repo
#   DELINKED, content same as repo                → re-symlink (no data lost)
#   DELINKED, content differs                     → ACCEPT LIVE: copy live
#                                                   into repo, then re-symlink.
#                                                   Repo gets the new content;
#                                                   user reviews via `git diff`.
#   WRONG-LINK (symlink to a different file)      → re-symlink to repo
#
# The "accept live" policy is intentional: this script is meant to run
# after a system update that legitimately changed a config — the new
# content should land in the repo, not be reverted.

set -euo pipefail

FIX=0
PROFILE=""
for arg in "$@"; do
  case "$arg" in
    --fix) FIX=1 ;;
    -h|--help) sed -n '2,/^$/p' -- "$0"; exit 0 ;;
    -*) echo "unknown flag: $arg" >&2; exit 2 ;;
    *)
      [[ -n "$PROFILE" ]] && { echo "multiple profiles given" >&2; exit 2; }
      PROFILE="$arg" ;;
  esac
done

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [[ -z "$PROFILE" ]]; then
  PROFILES=()
  for d in any-linux any-hyprland omarchy; do
    [[ -d "$REPO/$d/home" ]] && PROFILES+=("$d")
  done
else
  case "$PROFILE" in
    any-linux) PROFILES=(any-linux) ;;
    hyprland)  PROFILES=(any-linux any-hyprland) ;;
    omarchy)   PROFILES=(any-linux any-hyprland omarchy) ;;
    *) echo "unknown profile: $PROFILE" >&2; exit 2 ;;
  esac
fi

drift=0
fixed=0

for profile in "${PROFILES[@]}"; do
  tree="$REPO/$profile/home"
  [[ -d "$tree" ]] || continue

  # Directories with a .dotfiles-link-dir marker are linked whole (see setup.sh).
  while IFS= read -r -d '' marker; do
    src="$(dirname -- "$marker")"
    rel="${src#"$tree"/}"
    dst="$HOME/$rel"
    [[ -L "$dst" && -e "$dst" && "$(readlink -f -- "$dst")" == "$(readlink -f -- "$src")" ]] && continue

    drift=$((drift + 1))
    if [[ -d "$dst" && ! -L "$dst" ]]; then
      # A real directory: could hold live edits, so never auto-replace it.
      echo "[$profile] DELINKED-DIR (fix by hand)    $rel/"
      echo "    copy any live changes into the repo, remove it, then run setup.sh"
      continue
    fi
    echo "[$profile] MISSING-DIR / WRONG-LINK      $rel/"
    if (( FIX )); then
      [[ -L "$dst" ]] && rm -- "$dst"
      mkdir -p -- "$(dirname -- "$dst")"
      ln -s -- "$src" "$dst"
      echo "    -> linked dir"
      fixed=$((fixed + 1))
    fi
  done < <(find "$tree" -name .dotfiles-link-dir -type f -print0)

  while IFS= read -r -d '' src; do
    rel="${src#"$tree"/}"
    dst="$HOME/$rel"

    # Correct symlink — no drift.
    if [[ -L "$dst" && -e "$dst" && "$(readlink -f -- "$dst")" == "$(readlink -f -- "$src")" ]]; then
      continue
    fi

    # Missing.
    if [[ ! -e "$dst" && ! -L "$dst" ]]; then
      drift=$((drift + 1))
      echo "[$profile] MISSING                       $rel"
      if (( FIX )); then
        mkdir -p -- "$(dirname -- "$dst")"
        ln -s -- "$src" "$dst"
        echo "    -> restored from repo"
        fixed=$((fixed + 1))
      fi
      continue
    fi

    # Broken symlink.
    if [[ -L "$dst" && ! -e "$dst" ]]; then
      drift=$((drift + 1))
      echo "[$profile] BROKEN-LINK                   $rel"
      if (( FIX )); then
        rm -- "$dst"
        ln -s -- "$src" "$dst"
        echo "    -> re-symlinked"
        fixed=$((fixed + 1))
      fi
      continue
    fi

    # Symlink pointing to wrong file.
    if [[ -L "$dst" ]]; then
      drift=$((drift + 1))
      echo "[$profile] WRONG-LINK $(readlink -- "$dst") $rel"
      if (( FIX )); then
        rm -- "$dst"
        ln -s -- "$src" "$dst"
        echo "    -> re-symlinked"
        fixed=$((fixed + 1))
      fi
      continue
    fi

    # Regular file at target — symlink got replaced (e.g. by sed -i).
    drift=$((drift + 1))
    if cmp -s -- "$dst" "$src"; then
      echo "[$profile] DELINKED (content same)       $rel"
      if (( FIX )); then
        rm -- "$dst"
        ln -s -- "$src" "$dst"
        echo "    -> re-symlinked"
        fixed=$((fixed + 1))
      fi
    else
      echo "[$profile] DELINKED (content changed)    $rel"
      if (( FIX )); then
        cp -- "$dst" "$src"
        rm -- "$dst"
        ln -s -- "$src" "$dst"
        echo "    -> live content moved into repo, re-symlinked"
        fixed=$((fixed + 1))
      else
        diff_lines=$(diff -u -- "$src" "$dst" 2>/dev/null | wc -l)
        echo "    diff: $diff_lines lines (run with --fix to accept live state)"
      fi
    fi
  done < <(find "$tree" -type d -exec test -e '{}/.dotfiles-link-dir' \; -prune \
             -o \( -type f -o -type l \) -print0)
done

echo
if (( FIX )); then
  echo "fixed=$fixed drift=$drift"
  exit 0
elif (( drift > 0 )); then
  echo "$drift drift(s) detected. Re-run with --fix to repair."
  exit 1
else
  echo "no drift."
fi
