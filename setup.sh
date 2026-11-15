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
#   --no-clone    skip symlinking external trees into $HOME (e.g. ~/.oh-my-zsh)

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

# External trees that live inside this repo and get symlinked whole
# into $HOME (rather than file-by-file). Each entry:
#   "<repo-relative-path>|<symlink-target-in-$HOME>"
# oh-my-zsh used to be a git submodule; it is now inlined as plain
# tracked files (see CLAUDE.md), so there is nothing to clone.
EXTERNAL_DIRS=(
  "external/oh-my-zsh|$HOME/.oh-my-zsh"
)

if (( ! NO_CLONE )); then
  for entry in "${EXTERNAL_DIRS[@]}"; do
    rel="${entry%%|*}"
    dst="${entry##*|}"
    src="$REPO/$rel"

    if [[ ! -d "$src" ]]; then
      echo "warning: $rel not present" >&2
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

# A directory holding a `.dotfiles-link-dir` marker is symlinked whole instead
# of file by file (e.g. Omarchy shell plugins, whose validator rejects symlinked
# files inside the plugin folder). Its contents are skipped by the file loop.
link_dir() {
  local profile="$1" src="$2" rel="$3" dst="$HOME/$3"

  if [[ -L "$dst" && -e "$dst" && "$(readlink -f -- "$dst")" == "$(readlink -f -- "$src")" ]]; then
    unchanged=$((unchanged + 1))
    return
  fi

  # A real directory holding only symlinks into $src is the old file-by-file
  # layout; it can be replaced without a backup.
  local old_layout=0
  if [[ -d "$dst" && ! -L "$dst" ]] \
     && [[ -z "$(find "$dst" -mindepth 1 ! -type d ! \( -type l -lname "$src/*" \) -print -quit)" ]]; then
    old_layout=1
  fi

  if (( DRY_RUN )); then
    if (( old_layout )); then echo "[$profile] WOULD relink dir (was per-file)  $rel/"
    elif [[ -e "$dst" || -L "$dst" ]]; then echo "[$profile] WOULD backup+link dir  $rel/"
    else echo "[$profile] WOULD link dir         $rel/"
    fi
    return
  fi

  mkdir -p -- "$(dirname -- "$dst")"
  if (( old_layout )); then
    rm -r -- "$dst"
  elif [[ -e "$dst" || -L "$dst" ]]; then
    backup="$dst.pre-dotfiles.$TIMESTAMP"
    mv -- "$dst" "$backup"
    backups+=("$backup")
    backed_up=$((backed_up + 1))
  fi
  ln -s -- "$src" "$dst"
  echo "[$profile] linked dir $rel/"
  linked=$((linked + 1))
}

for profile in "${PROFILES[@]}"; do
  tree="$REPO/$profile/home"
  [[ -d "$tree" ]] || continue

  while IFS= read -r -d '' marker; do
    dir="$(dirname -- "$marker")"
    link_dir "$profile" "$dir" "${dir#"$tree"/}"
  done < <(find "$tree" -name .dotfiles-link-dir -type f -print0)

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
  done < <(find "$tree" -type d -exec test -e '{}/.dotfiles-link-dir' \; -prune \
             -o \( -type f -o -type l \) -print0)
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
