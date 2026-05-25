#!/usr/bin/env bash
# Convenience wrapper: launches this version's isolated claude session
# by delegating to the meta repo's scripts/launch.sh.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NAME="$(basename "$HERE")"
META="$(cd "$HERE/../.." && pwd)"
exec "$META/scripts/launch.sh" "$NAME" "$@"
