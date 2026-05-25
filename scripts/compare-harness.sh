#!/usr/bin/env bash
# Diff the harness assets between two versions, excluding runtime state.
# usage: compare-harness.sh <version-A> <version-B>
set -euo pipefail

META_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
A="${1:?usage: compare-harness.sh <A> <B>}"
B="${2:?usage: compare-harness.sh <A> <B>}"

A_DIR="$META_ROOT/versions/$A/.home/.claude"
B_DIR="$META_ROOT/versions/$B/.home/.claude"

[ -d "$A_DIR" ] || { echo "no such version: $A" >&2; exit 1; }
[ -d "$B_DIR" ] || { echo "no such version: $B" >&2; exit 1; }

echo "==> diff $A  <->  $B (excluding runtime state)"
diff -r -u \
  --exclude=projects \
  --exclude=sessions \
  --exclude=file-history \
  --exclude=telemetry \
  --exclude=statsig \
  --exclude=shell-snapshots \
  --exclude=plugins \
  --exclude=cache \
  --exclude=tasks \
  --exclude=session-env \
  --exclude=paste-cache \
  --exclude=backups \
  --exclude=.credentials.json \
  --exclude='*.jsonl' \
  --exclude='*.bak.*' \
  --exclude=stats-cache.json \
  --exclude=policy-limits.json \
  --exclude=mcp-needs-auth-cache.json \
  --exclude=.last-cleanup \
  "$A_DIR" "$B_DIR" || true
