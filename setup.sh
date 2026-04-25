#!/usr/bin/env bash
# setup.sh — apply layered dotfiles for one of three profiles.
#
#   ./setup.sh any-linux   # universal: shells, editors, terminals, TUI tools
#   ./setup.sh hyprland    # any-linux + Hyprland-stack WM configs
#   ./setup.sh omarchy     # any-linux + hyprland + omarchy-distro extras
#
# Profiles are cumulative. Each profile holds a `home/` subtree that
# mirrors $HOME, and every file inside is symlinked to the matching
# path under $HOME (creating intermediate dirs as needed).
#
# Re-runs are idempotent. Pre-existing files at the target are:
#   - left alone if already a correct symlink
#   - silently replaced if their content is byte-identical to the source
#   - backed up to <path>.pre-dotfiles.<timestamp> otherwise
#
# Flags:
#   --dry-run     show what would change, no fs writes
#   --no-clone    skip cloning external repos (oh-my-zsh)

set -euo pipefail

DRY_RUN=0
NO_CLONE=0
PROFILE=""
for arg in "$@"; do
  case "$arg" in
    --dry-run)  DRY_RUN=1 ;;
    --no-clone) NO_CLONE=1 ;;
    -h|--help)
      sed -n '2,/^$/p' -- "$0"; exit 0 ;;
    -*) echo "unknown flag: $arg" >&2; exit 2 ;;
    *)
      [[ -n "$PROFILE" ]] && { echo "multiple profiles given" >&2; exit 2; }
      PROFILE="$arg" ;;
  esac
done

case "${PROFILE:-}" in
  any-linux) PROFILES=(any-linux) ;;
  hyprland)  PROFILES=(any-linux any-hyprland) ;;
  omarchy)   PROFILES=(any-linux any-hyprland omarchy) ;;
  "")
    echo "usage: $0 [--dry-run] [--no-clone] <any-linux|hyprland|omarchy>" >&2
    exit 2 ;;
  *) echo "unknown profile: $PROFILE" >&2; exit 2 ;;
esac

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"

# External repos that the dotfiles depend on. Cloned only if missing.
# Kept in their own remotes so upstream (kickstart, ohmyzsh, etc.) can
# still be pulled into them.
EXTERNAL_REPOS=(
  "git@github.com:Marek324/.oh-my-zsh.git|$HOME/.oh-my-zsh"
)

if (( ! NO_CLONE )); then
  for entry in "${EXTERNAL_REPOS[@]}"; do
    url="${entry%%|*}"
    dst="${entry##*|}"
    [[ -e "$dst" ]] && continue
    if (( DRY_RUN )); then
      echo "WOULD clone     $url -> $dst"
    else
      echo "cloning $url -> $dst"
      git clone -- "$url" "$dst"
    fi
  done
fi

linked=0
unchanged=0
replaced_identical=0
backed_up=0
backups=()

for profile in "${PROFILES[@]}"; do
  tree="$REPO/$profile/home"
  [[ -d "$tree" ]] || continue

  while IFS= read -r -d '' src; do
    rel="${src#"$tree"/}"
    dst="$HOME/$rel"

    if [[ -L "$dst" && -e "$dst" && "$(readlink -f -- "$dst")" == "$(readlink -f -- "$src")" ]]; then
      unchanged=$((unchanged + 1))
      continue
    fi

    if (( DRY_RUN )); then
      if [[ -L "$dst" && ! -e "$dst" ]]; then
        echo "[$profile] WOULD relink (broken)  $rel"
      elif [[ -e "$dst" ]] && cmp -s -- "$dst" "$src"; then
        echo "[$profile] WOULD replace (same)   $rel"
      elif [[ -e "$dst" || -L "$dst" ]]; then
        echo "[$profile] WOULD backup+link      $rel"
      else
        echo "[$profile] WOULD link             $rel"
      fi
      continue
    fi

    mkdir -p -- "$(dirname -- "$dst")"

    if [[ -L "$dst" && ! -e "$dst" ]]; then
      rm -- "$dst"
    elif [[ -e "$dst" ]]; then
      if cmp -s -- "$dst" "$src"; then
        rm -- "$dst"
        replaced_identical=$((replaced_identical + 1))
      else
        backup="$dst.pre-dotfiles.$TIMESTAMP"
        mv -- "$dst" "$backup"
        backups+=("$backup")
        backed_up=$((backed_up + 1))
      fi
    fi

    ln -s -- "$src" "$dst"
    echo "[$profile] linked $rel"
    linked=$((linked + 1))
  done < <(find "$tree" \( -type f -o -type l \) -print0)
done

echo
if (( DRY_RUN )); then
  echo "(dry run, nothing changed)"
else
  echo "profile=$PROFILE  linked=$linked  identical-replaced=$replaced_identical  unchanged=$unchanged  backed_up=$backed_up"
  if (( backed_up > 0 )); then
    echo "backups:"
    printf '  %s\n' "${backups[@]}"
  fi
fi
