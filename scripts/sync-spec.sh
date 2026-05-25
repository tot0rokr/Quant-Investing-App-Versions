#!/usr/bin/env bash
# Copy meta-repo SPEC.md into one or all version submodules.
# usage: sync-spec.sh [<version-name>|--all]
set -euo pipefail

META_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$META_ROOT/SPEC.md"

if [ ! -f "$SRC" ]; then
  echo "no SPEC.md at $SRC" >&2
  exit 1
fi

sync_one() {
  local v="$1"
  local dir="$META_ROOT/versions/$v"
  local dest="$dir/SPEC.md"
  if [ ! -d "$dir" ]; then
    echo "skip: $v (no such version)" >&2
    return
  fi
  if [ -e "$dest" ] && ! diff -q "$SRC" "$dest" >/dev/null 2>&1; then
    echo "--- $v has drift: ---"
    diff -u "$dest" "$SRC" || true
    echo "---"
  fi
  cp "$SRC" "$dest"
  echo "synced: $v"
}

target="${1:---all}"
if [ "$target" = "--all" ]; then
  for d in "$META_ROOT/versions"/*/; do
    [ -d "$d" ] || continue
    sync_one "$(basename "$d")"
  done
else
  sync_one "$target"
fi
