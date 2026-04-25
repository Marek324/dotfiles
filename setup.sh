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

linked=0
unchanged=0
replaced_identical=0
backed_up=0
backups=()

# External repos pulled in as git submodules. Each entry:
#   "<repo-relative-path>|<symlink-target-in-$HOME>"
# setup.sh auto-runs `git submodule update --init` if the submodule
# directory is empty (typical after a plain `git clone` without
# --recurse-submodules), then symlinks the whole tree into $HOME.
EXTERNAL_DIRS=(
  "external/oh-my-zsh|$HOME/.oh-my-zsh"
)

if (( ! NO_CLONE )); then
  if [[ -f "$REPO/.gitmodules" ]] && command -v git >/dev/null 2>&1; then
    if (cd "$REPO" && git submodule status 2>/dev/null | grep -qE '^-'); then
      if (( DRY_RUN )); then
        echo "WOULD git submodule update --init --recursive"
      else
        echo "initializing submodules..."
        (cd "$REPO" && git submodule update --init --recursive)
      fi
    fi
  fi

  for entry in "${EXTERNAL_DIRS[@]}"; do
    rel="${entry%%|*}"
    dst="${entry##*|}"
    src="$REPO/$rel"

    if [[ ! -d "$src" ]]; then
      echo "warning: $rel not present (submodule not initialized?)" >&2
      continue
    fi

    if [[ -L "$dst" && -e "$dst" && "$(readlink -f -- "$dst")" == "$(readlink -f -- "$src")" ]]; then
      continue
    fi

    if (( DRY_RUN )); then
      if [[ -e "$dst" || -L "$dst" ]]; then
        echo "WOULD backup+link $rel -> $dst"
      else
        echo "WOULD link        $rel -> $dst"
      fi
      continue
    fi

    if [[ -e "$dst" || -L "$dst" ]]; then
      backup="$dst.pre-dotfiles.$TIMESTAMP"
      mv -- "$dst" "$backup"
      backups+=("$backup")
      backed_up=$((backed_up + 1))
    fi
    ln -s -- "$src" "$dst"
    echo "linked $rel -> $dst"
    linked=$((linked + 1))
  done
fi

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

# Bootstrap git identity. The tracked ~/.config/git/config does an
# [include] of ~/.config/git/config.local, which is intentionally
# untracked so this repo can be shared without hardcoding personal
# info. If it's missing, offer to create it from prompted input.
GIT_IDENTITY="$HOME/.config/git/config.local"
if [[ ! -e "$GIT_IDENTITY" ]]; then
  echo
  if (( DRY_RUN )); then
    echo "WOULD prompt for git identity ($GIT_IDENTITY missing)"
  elif [[ ! -t 0 ]]; then
    echo "warning: $GIT_IDENTITY missing; not a TTY, skipping prompt." >&2
    echo "         create it manually — see SECRETS.md and config.local.example" >&2
  else
    echo "git identity ($GIT_IDENTITY) missing — set it now (Enter to skip):"
    default_name="$(git config --global --get user.name 2>/dev/null || true)"
    default_email="$(git config --global --get user.email 2>/dev/null || true)"
    if [[ -n "$default_name" ]]; then
      read -r -p "  user.name  [$default_name]: " name
      name="${name:-$default_name}"
    else
      read -r -p "  user.name:  " name
    fi
    if [[ -n "$default_email" ]]; then
      read -r -p "  user.email [$default_email]: " email
      email="${email:-$default_email}"
    else
      read -r -p "  user.email: " email
    fi
    if [[ -n "$name" && -n "$email" ]]; then
      mkdir -p -- "$(dirname -- "$GIT_IDENTITY")"
      cat > "$GIT_IDENTITY" <<EOF
[user]
	name = $name
	email = $email
EOF
      chmod 644 -- "$GIT_IDENTITY"
      echo "wrote $GIT_IDENTITY"
    else
      echo "skipped; create $GIT_IDENTITY manually later"
    fi
  fi
fi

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
