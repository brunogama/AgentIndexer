# Claude Code / Agentic Workflow Contract

This repo uses **deterministic indexing** to reduce hallucinations and speed up navigation.

## Always do this first
1) Ensure indexes are fresh:
   - `Scripts/agent-index-update.sh`

2) Retrieve facts from artifacts (do not guess):
   - `Docs/AgentIndex/modules.json` for module layout
   - `Docs/AgentIndex/public_api.jsonl` for exported API
   - `Docs/AgentIndex/refs.jsonl` for "where used"
   - `Docs/AgentIndex/calls.jsonl` for call sites
   - `Docs/AgentIndex/violations.jsonl` for layering issues

## Context injection template (copy into Claude Code prompt)
- Attach / include:
  - Docs/AgentIndex/manifest.json
  - Docs/AgentIndex/modules.json
  - Docs/AgentIndex/public_api.jsonl
  - Docs/AgentIndex/symbols.jsonl
  - Docs/AgentIndex/refs.jsonl
  - Docs/AgentIndex/calls.jsonl
  - Docs/AgentIndex/violations.jsonl

## Retrieval Router
- If user asks "what is X / API of X": query `symbol` or `api`
- If user asks "where used": query `refs`
- If user asks "who calls": query `calls`
- If user asks about architecture: query `violations` + modules

## Output requirements
- Provide file paths and symbol IDs.
- Avoid sweeping changes; prefer narrow diffs.
- Never introduce UI imports in Domain.
