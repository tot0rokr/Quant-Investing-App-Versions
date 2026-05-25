#!/usr/bin/env bash
# Launch a version's isolated Claude session.
# usage: launch.sh <version-name> [extra claude args...]
set -euo pipefail

META_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${1:?usage: launch.sh <version-name> [claude-args...]}"
shift || true

VERSION_DIR="$META_ROOT/versions/$VERSION"
if [ ! -d "$VERSION_DIR" ]; then
  echo "no such version: $VERSION_DIR" >&2
  echo "available:" >&2
  ls -1 "$META_ROOT/versions" 2>/dev/null >&2 || true
  exit 1
fi

cd "$VERSION_DIR"
mkdir -p .home/.claude/skills

# Bootstrap symlinks from real $HOME for auth / git identity / ssh.
# These are the ONLY things shared with the real home.
ln -snf "$HOME/.claude/.credentials.json" .home/.claude/.credentials.json
ln -snf "$HOME/.gitconfig"                .home/.gitconfig
ln -snf "$HOME/.ssh"                      .home/.ssh

# bell / noti skill symlinks are created at scaffold time by new-version.sh
# and tracked in git as symlinks. No re-bootstrap needed here.

echo "==> launching isolated claude in $VERSION_DIR"
echo "    HOME = $PWD/.home"
exec env HOME="$PWD/.home" claude "$@"
