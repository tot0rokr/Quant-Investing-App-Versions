#!/usr/bin/env bash
# Scaffold a new version submodule from templates/NEW_PROJECT.
# usage: new-version.sh <version-name>
set -euo pipefail

META_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAME="${1:?usage: new-version.sh <version-name>}"
DEST="$META_ROOT/versions/$NAME"

if [ -e "$DEST" ]; then
  echo "already exists: $DEST" >&2
  exit 1
fi

echo "==> copy templates/NEW_PROJECT -> versions/$NAME"
cp -r "$META_ROOT/templates/NEW_PROJECT" "$DEST"

echo "==> link bell + noti skills (the only inherited skills)"
mkdir -p "$DEST/.home/.claude/skills"
ln -snf "$HOME/agents/universal/skills/bell" "$DEST/.home/.claude/skills/bell"
ln -snf "$HOME/agents/universal/skills/noti" "$DEST/.home/.claude/skills/noti"

echo "==> sync SPEC.md into new version (before first commit)"
"$META_ROOT/scripts/sync-spec.sh" "$NAME"

echo "==> git init submodule"
(
  cd "$DEST"
  git init -q
  git add -A
  git -c user.useConfigOnly=false commit -q -m "scaffold $NAME from NEW_PROJECT template"
)

echo "==> register submodule in meta repo"
(
  cd "$META_ROOT"
  # protocol.file.allow=always is required since CVE-2022-39253 (git 2.38+)
  # for adding submodules from local file paths.
  git -c protocol.file.allow=always submodule add "./versions/$NAME" "versions/$NAME"
)

cat <<EOF

Created version: $NAME
Next steps:
  1. cd versions/$NAME
  2. Edit README.md to state your harness hypothesis
  3. Add any extra skills/agents/commands/MCPs into .home/.claude/ or .mcp.json
  4. ./launch.sh   (enters the isolated environment)
EOF
