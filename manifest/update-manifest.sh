#!/usr/bin/env bash
# Refresh the manifests from the current system, so the repo can rebuild this
# machine (manifest/restore.sh). update-all runs this; the changes show up as
# drift to review and commit.

set -euo pipefail

DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# Packages.
pacman -Qqe >"$DIR/pacman-explicit.txt"
pacman -Qqm >"$DIR/pacman-aur.txt"

# uv tools, one requirement per line, extras included (name[extra,...]).
if command -v uv >/dev/null; then
  for receipt in "${UV_TOOL_DIR:-$HOME/.local/share/uv/tools}"/*/uv-receipt.toml; do
    [[ -f $receipt ]] || continue
    python3 - "$receipt" <<'EOF'
import sys, tomllib
req = tomllib.load(open(sys.argv[1], "rb"))["tool"]["requirements"][0]
extras = req.get("extras") or []
print(req["name"] + (f"[{','.join(extras)}]" if extras else ""))
EOF
  done | sort >"$DIR/uv-tools.txt"
fi

# pipx packages that provide a command. One with no apps is a library, which
# pipx install refuses on a fresh machine, so it is left out.
if command -v pipx >/dev/null; then
  pipx list --json | python3 -c '
import json, sys
for name, venv in sorted(json.load(sys.stdin)["venvs"].items()):
    main = venv["metadata"]["main_package"]
    if main.get("apps"):
        print(main["package_or_url"])
' >"$DIR/pipx-tools.txt"
fi

# cargo crates from crates.io, pinned (name@version): tools like
# wasm-bindgen-cli must match the projects they build. Ones installed from a local path can't be
# reinstalled from here, so they are listed as comments.
if command -v cargo >/dev/null; then
  cargo install --list | awk -v home="$HOME" '
    /^[^ ].*:$/ {
      name = $1
      if ($0 ~ /\(\//) { sub(/.*\(/, ""); sub(/\):$/, ""); sub("^" home, "~"); print "# " name ": installed from " $0 ", reinstall by hand" }
      else { v = $2; sub(/^v/, "", v); sub(/:$/, "", v); print name "@" v }
    }' | sort >"$DIR/cargo-tools.txt"
fi

# omarchy look: theme, monospace font, and themes installed from git (by URL),
# applied by restore.sh.
if command -v omarchy >/dev/null; then
  {
    echo "theme=$(cat "$HOME/.local/state/omarchy/current/theme.name")"
    echo "font=$(omarchy font current)"
    for cfg in "$HOME"/.config/omarchy/themes/*/.git/config; do
      [[ -f $cfg ]] || continue
      url=$(git config -f "$cfg" remote.origin.url 2>/dev/null) && echo "theme-repo=$url"
    done
  } >"$DIR/omarchy.txt"
fi

# omarchy settings that live in ~/.local/state/omarchy (set through its menus):
# default apps, toggles, per-workspace layouts, power profiles, merged
# workspaces. Copied, not symlinked: omarchy turns some off by deleting the
# file, and verify.sh --fix would put a symlink right back. Runtime state,
# sign-ins (agent-accounts) and the weather location are left out on purpose.
STATE="$HOME/.local/state/omarchy"
if [[ -d $STATE ]]; then
  rm -rf -- "$DIR/omarchy-state"
  mkdir -p "$DIR/omarchy-state"
  for p in defaults toggles workspace-layouts powerprofiles monitors/workspaces-merged; do
    [[ -e $STATE/$p ]] || continue
    mkdir -p "$DIR/omarchy-state/$(dirname "$p")"
    cp -a -- "$STATE/$p" "$DIR/omarchy-state/$p"
  done
fi

# GNOME/GTK settings (theme, fonts, file chooser, Evince, Nautilus), minus
# window geometry and other per-session noise.
if command -v dconf >/dev/null; then
  dconf dump / | awk '
    /^\[/ { section = $0; next }
    /^$/ { next }
    /^(window-size|window-position|initial-size|maximized|sidebar-width|sidebar-size|selected-color|custom-colors|migrated-gtk-settings)=/ { next }
    { if (section != printed) { if (printed != "") print ""; print section; printed = section }; print }
  ' >"$DIR/dconf.ini"
fi

# System files tracked in system/: copy the live versions back, so changes
# made on the machine show up as drift. Root-only files are skipped.
SYS="$(dirname -- "$DIR")/system"
board=$(cat /sys/class/dmi/id/board_name 2>/dev/null || true)
for root in "$SYS/all/files" ${board:+"$SYS/machine/$board/files"}; do
  [[ -d $root ]] || continue
  while IFS= read -r -d '' f; do
    live=/${f#"$root"/}
    [[ -r $live ]] && ! cmp -s "$live" "$f" && cp -- "$live" "$f"
  done < <(find "$root" -type f -print0)
done

echo "updated:"
wc -l "$DIR"/*.txt
