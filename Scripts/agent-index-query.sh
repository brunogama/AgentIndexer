#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

KIND="${1:-symbol}"
PATTERN="${2:-}"

swift run -c release --package-path "$ROOT/Tools/AgentIndexer" agent-index query "$KIND" "$PATTERN" --repo-root "$ROOT"
