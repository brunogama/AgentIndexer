#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

swift run -c release --package-path "$ROOT/Tools/AgentIndexer" agent-index update --repo-root "$ROOT" --config "agent-index.json"
