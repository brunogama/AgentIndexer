# Contributing

## Setup
- Install Xcode
- Ensure `sourcekitten` is installed if you enable docs
- Run:
  - `swift build -c release --package-path Tools/AgentIndexer`

## Before committing
- `Scripts/agent-index-update.sh`
- Review `Docs/AgentIndex/violations.jsonl`

## Git hooks
- Copy templates:
  - `cp Hooks/pre-commit .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit`
  - `cp Hooks/pre-push .git/hooks/pre-push && chmod +x .git/hooks/pre-push`
