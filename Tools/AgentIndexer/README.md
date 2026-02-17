# AgentIndexer (agent-index)

Deterministic, machine-queryable indexing for Swift monorepos and single SPM packages.

This is built for **agentic coding**:
- fast symbol lookup (no wandering)
- verified references ("where used") via compiler index (IndexStoreDB)
- best-effort call graph edges (call site -> inferred caller function)
- architecture enforcement (layer rules, import scanning)
- optional SourceKitten "doc" capture for richer symbol docs

## What it generates

Output folder (default `Docs/AgentIndex/`):

- `modules.json` — discovered modules + layers per selected packages
- `symbols.jsonl` — symbol index (SwiftSyntax)
- `public_api.jsonl` — public/open API symbols
- `refs.jsonl` — references/occurrences (IndexStoreDB)
- `calls.jsonl` — call edges (IndexStoreDB call sites + SwiftSyntax caller inference)
- `violations.jsonl` — layer violations (imports vs rules)
- `diagnostics.jsonl` — indexing warnings/errors
- `manifest.json` — build + tool + config stamp
- `.indexstoredb/` — local acceleration DB (safe to delete/rebuild)

## Requirements

- macOS 14+
- Xcode installed (for `libIndexStore.dylib` and workspace builds)
- `indexstore-db` is pulled as an SPM dependency (library)
- Optional: `sourcekitten` in PATH for doc capture

## Install into your repo

Recommended location:

```
Tools/AgentIndexer/
```

Copy the whole `Tools/AgentIndexer` folder from this archive.

Add a config file at repo root:

```
agent-index.json
```

## Build

```
swift build -c release --package-path Tools/AgentIndexer
```

## Run

Full index (force rebuild artifacts and merge):

```
swift run -c release --package-path Tools/AgentIndexer agent-index update --clean
```

Incremental (uses `git diff --name-only` to select affected modules):

```
swift run -c release --package-path Tools/AgentIndexer agent-index update
```

Force build before indexing (uses config.build.* workspace/scheme):

```
swift run -c release --package-path Tools/AgentIndexer agent-index update --build
```

Skip build:

```
swift run -c release --package-path Tools/AgentIndexer agent-index update --no-build
```

Query:

```
swift run -c release --package-path Tools/AgentIndexer agent-index query symbol Networking
swift run -c release --package-path Tools/AgentIndexer agent-index query refs "SomeType"
swift run -c release --package-path Tools/AgentIndexer agent-index query calls "validate"
swift run -c release --package-path Tools/AgentIndexer agent-index query violations
```

## Notes about call graph

IndexStoreDB exposes call-site occurrences reliably. Determining the caller symbol USR perfectly is hard without additional index queries.
This tool uses a pragmatic method:
- call site (file, line)
- find the narrowest enclosing function/init span in that file (SwiftSyntax)
- assign that as caller

This is good enough for agent navigation and "who is calling X" in practice.

## CI / Hooks

See:
- `Scripts/agent-index-update.sh`
- `Hooks/pre-commit`
- `.cursor/` and `CLAUDE.md` for agent injection patterns.
