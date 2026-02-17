import Foundation
import IndexStoreDB

public enum AgentIndexer {

  public static func run(
    repoRoot: String,
    out: String,
    configPath: String,
    packagesOverride: [String],
    clean: Bool,
    buildRequested: Bool,
    noBuild: Bool,
    includeDocs: Bool
  ) throws {

    let root = FilePath.absolute(repoRoot)
    let cfg = try ConfigLoader.load(from: root.appending(configPath))
    let outDir = root.appending(out)
    let store = try FileStore(root: outDir)

    let packageInputs = packagesOverride.isEmpty ? cfg.packages : packagesOverride
    let resolved = try PackageResolver(repoRoot: root).resolve(inputs: packageInputs)
    let graph = try ModuleGraphBuilder.build(packages: resolved, config: cfg)

    // Optional build trigger.
    if (cfg.build.enabled || buildRequested) && !noBuild {
      if !cfg.build.enabled && buildRequested {
        throw NSError(domain: "AgentIndexer", code: 1, userInfo: [NSLocalizedDescriptionKey: "buildRequested=true but config.build.enabled=false"])
      }
      try XcodeBuilder.build(repoRoot: root, build: cfg.build)
    }

    let planner = IndexPlanner(repoRoot: root)
    let plan = planner.plan(graph: graph, clean: clean)
    let affected = plan.affectedModules

    // SwiftSyntax symbols + callers
    let syntax = SwiftSyntaxSymbolIndexer()
    let symbolsResult = syntax.index(modules: affected.isEmpty && clean ? graph.modules : affected, excludePaths: cfg.indexing.excludePaths)

    // Call span builder (accurate line spans)
    var callersByFile: [String: [SwiftSyntaxSymbolIndexer.CallerSpan]] = [:]
    for m in (affected.isEmpty && clean ? graph.modules : affected) {
      let files = Paths.swiftFiles(under: URL(fileURLWithPath: m.sourceDir), excluding: cfg.indexing.excludePaths)
      let fileMap = CallerSpanBuilder.buildCallersByFile(files: files, moduleName: m.name)
      for (k, v) in fileMap { callersByFile[k, default: []].append(contentsOf: v) }
    }

    let symbols = cfg.indexing.publicOnly
      ? symbolsResult.symbols.filter { $0.access == "public" || $0.access == "open" }
      : symbolsResult.symbols

    let publicAPI = PublicAPIExtractor.extract(from: symbols)

    // Imports + violations
    let importMap = try ImportScanner(excludePaths: cfg.indexing.excludePaths).scanImports(modules: affected.isEmpty && clean ? graph.modules : affected, repoRoot: root)
    let violations = ArchitectureValidator(rules: cfg.rules, layerByModule: graph.layerByName).validate(importMap: importMap)

    // Write/merge artifacts
    try store.writeJSON(graph, name: "modules.json")
    try store.mergeJSONL(symbols, id: { $0.id }, name: "symbols.jsonl")
    try store.mergeJSONL(publicAPI, id: { $0.id }, name: "public_api.jsonl")
    try store.mergeJSONL(violations, id: { $0.id }, name: "violations.jsonl")
    try store.appendJSONL(symbolsResult.diagnostics, name: "diagnostics.jsonl")

    // IndexStoreDB refs + calls (requires DerivedData index store)
    if cfg.indexstore.enabled {
      let derived = root.appending(cfg.build.derivedData)
      guard let indexStore = IndexStoreLocator.findIndexStore(derivedData: derived) else {
        throw NSError(domain: "AgentIndexer", code: 2, userInfo: [NSLocalizedDescriptionKey: "IndexStore not found at \(derived.string). Run with build enabled or point config.build.derivedData to a built path."])
      }

      let dbDir = root.appending(cfg.indexstore.databaseDir)
      try FileManager.default.createDirectory(atPath: dbDir.string, withIntermediateDirectories: true)
      let dbPath = dbDir.appending("db")

      let provider = try IndexStoreDBProvider(
        indexStorePath: indexStore,
        databasePath: dbPath,
        libIndexStoreDylib: cfg.indexstore.libIndexStoreDylib
      )
      provider.refresh()

      // Build USR set from canonical occurrences of symbol names (stable)
      // This avoids needing USR in SwiftSyntax layer.
      let symbolNames = Set(symbols.map { $0.symbol })
      var refsOut: [RefRecord] = []
      var callsOut: [CallEdge] = []

      // Map file -> caller spans for best-effort caller inference at callsites
      let allCallersByFile = callersByFile

      for name in symbolNames {
        let canon = provider.canonicalOccurrences(ofName: name)
        for c in canon {
          let usr = c.symbol.usr
          // Refs
          for o in provider.refs(forUSR: usr) {
            if o.location.isSystem { continue }
            refsOut.append(RefRecord(
              usr: o.symbol.usr,
              name: o.symbol.name,
              kind: String(describing: o.symbol.kind),
              roles: o.roles.description,
              moduleName: o.location.moduleName,
              path: o.location.path,
              line: o.location.line,
              column: o.location.utf8Column
            ))
          }
          // Calls
          for o in provider.calls(forUSR: usr) {
            if o.location.isSystem { continue }
            let callerGuess = inferCaller(file: o.location.path, line: o.location.line, callersByFile: allCallersByFile)
            callsOut.append(CallEdge(
              id: "\(callerGuess.callerId)->\(usr)@\(o.location.path):\(o.location.line):\(o.location.utf8Column)",
              callerId: callerGuess.callerId,
              callerName: callerGuess.callerName,
              calleeUSR: usr,
              calleeName: c.symbol.name,
              path: o.location.path,
              line: o.location.line,
              column: o.location.utf8Column
            ))
          }
        }
      }

      // Merge
      try store.mergeJSONL(refsOut, id: { $0.id }, name: "refs.jsonl")
      try store.mergeJSONL(callsOut, id: { $0.id }, name: "calls.jsonl")
    }

    // Manifest
    let manifest = Manifest(
      toolVersion: "0.3.0",
      timestamp: ISO8601DateFormatter().string(from: Date()),
      packages: packageInputs,
      affectedModules: (affected.isEmpty && !clean) ? [] : affected.map { $0.name },
      clean: clean,
      build: cfg.build,
      indexstore: cfg.indexstore,
      sourcekitten: cfg.sourcekitten
    )
    try store.writeJSON(manifest, name: "manifest.json")

    // SourceKitten docs
    if includeDocs {
      let docOut = outDir.appending("doc.jsonl")
      try SourceKittenDocIndexer.run(repoRoot: root, cfg: cfg, out: docOut)
    }
  }

  private static func inferCaller(file: String, line: Int, callersByFile: [String: [SwiftSyntaxSymbolIndexer.CallerSpan]]) -> (callerId: String, callerName: String) {
    guard let spans = callersByFile[file] else { return ("<unknown>", "<unknown>") }
    // prefer the narrowest span containing the line
    let containing = spans.filter { line >= $0.lineStart && line <= $0.lineEnd }
    if containing.isEmpty { return ("<unknown>", "<unknown>") }
    let best = containing.min { ($0.lineEnd - $0.lineStart) < ($1.lineEnd - $1.lineStart) }
    return (best?.callerId ?? "<unknown>", best?.callerName ?? "<unknown>")
  }
}
