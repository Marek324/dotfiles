#!/usr/bin/env bash
# Installs the commit-msg hook into the current repository (honours core.hooksPath).
# An existing, different commit-msg hook is kept as commit-msg.local and still runs first.
set -euo pipefail

source_hook="$(cd "$(dirname "$0")" && pwd)/commit-msg"
hooks="$(git rev-parse --git-path hooks)"
mkdir -p "$hooks"
hooks="$(cd "$hooks" && pwd)"
target="$hooks/commit-msg"

if [ -e "$target" ] && ! grep -q 'git-commit/scripts/install.sh' "$target"; then
    mv "$target" "$hooks/commit-msg.local"
    echo "kept the previous hook as $hooks/commit-msg.local"
fi

cat > "$target" <<EOF
#!/usr/bin/env bash
# Installed by ~/.claude/skills/git-commit/scripts/install.sh
set -e
[ -x "$hooks/commit-msg.local" ] && "$hooks/commit-msg.local" "\$1"
exec "$source_hook" "\$1"
EOF
chmod +x "$target" "$source_hook"
echo "commit-msg hook installed in $hooks"
