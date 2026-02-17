import ArgumentParser
import Foundation

public struct AgentIndex: ParsableCommand {
  public static let configuration = CommandConfiguration(
    commandName: "agent-index",
    abstract: "Swift monorepo intelligence indexer (SwiftSyntax + IndexStoreDB + SourceKitten).",
    subcommands: [
      Update.self,
      Query.self,
      Validate.self,
      Doctor.self
    ]
  )

  public init() {}

  public struct Update: ParsableCommand {
    public static let configuration = CommandConfiguration(abstract: "Build (optional) and update indexes.")

    @Option(name: .long, help: "Repo root (default: current directory).")
    public var repoRoot: String = "."

    @Option(name: .long, help: "Output dir (relative to repoRoot).")
    public var out: String = "Docs/AgentIndex"

    @Option(name: .long, help: "Config file path (relative to repoRoot).")
    public var config: String = "agent-index.json"

    @Option(name: .long, parsing: .upToNextOption, help: "Package inputs: Package.swift paths, package roots, or Sources/* paths. If omitted, config.packages is used.")
    public var packages: [String] = []

    @Flag(name: .long, help: "Force full reindex.")
    public var clean: Bool = false

    @Flag(name: .long, help: "Run xcodebuild before indexing (requires config.build).")
    public var build: Bool = false

    @Flag(name: .long, help: "Skip building even if config.build.enabled=true.")
    public var noBuild: Bool = false

    @Flag(name: .long, help: "Also produce doc.jsonl via SourceKitten shell-out.")
    public var doc: Bool = true

    public init() {}

    public func run() throws {
      try AgentIndexer.run(
        repoRoot: repoRoot,
        out: out,
        configPath: config,
        packagesOverride: packages,
        clean: clean,
        buildRequested: build,
        noBuild: noBuild,
        includeDocs: doc
      )
    }
  }

  public struct Query: ParsableCommand {
    public static let configuration = CommandConfiguration(abstract: "Query generated artifacts.")

    public enum Kind: String, ExpressibleByArgument {
      case symbol
      case api
      case refs
      case calls
      case violations
      case modules
    }

    @Argument public var kind: Kind
    @Argument public var pattern: String?

    @Option(name: .long) public var repoRoot: String = "."
    @Option(name: .long) public var out: String = "Docs/AgentIndex"

    public init() {}

    public func run() throws {
      try QueryEngine(repoRoot: repoRoot, out: out).run(kind: kind, pattern: pattern ?? "")
    }
  }

  public struct Validate: ParsableCommand {
    public static let configuration = CommandConfiguration(abstract: "Validate architecture (imports vs layer rules).")

    @Option(name: .long) public var repoRoot: String = "."
    @Option(name: .long) public var config: String = "agent-index.json"
    @Flag(name: .long) public var strict: Bool = false

    public init() {}

    public func run() throws {
      let root = FilePath.absolute(repoRoot)
      let cfg = try ConfigLoader.load(from: root.appending(config))
      let resolved = try PackageResolver(repoRoot: root).resolve(inputs: cfg.packages)
      let graph = try ModuleGraphBuilder.build(packages: resolved, config: cfg)

      let importMap = try ImportScanner(excludePaths: cfg.indexing.excludePaths).scanImports(modules: graph.modules, repoRoot: root)
      let violations = ArchitectureValidator(rules: cfg.rules, layerByModule: graph.layerByName).validate(importMap: importMap)
      if !violations.isEmpty {
        print(JSON.pretty(violations))
        if strict { throw ExitCode.failure }
      }
    }
  }

  public struct Doctor: ParsableCommand {
    public static let configuration = CommandConfiguration(abstract: "Sanity checks for setup.")

    @Option(name: .long) public var repoRoot: String = "."
    @Option(name: .long) public var config: String = "agent-index.json"

    public init() {}

    public func run() throws {
      let root = FilePath.absolute(repoRoot)
      let cfg = try ConfigLoader.load(from: root.appending(config))
      let resolved = try PackageResolver(repoRoot: root).resolve(inputs: cfg.packages)
      let graph = try ModuleGraphBuilder.build(packages: resolved, config: cfg)
      print("packages:", resolved.map { $0.rootDir.string })
      print("modules:", graph.modules.map { "\($0.package)::\($0.name)[\($0.layer.rawValue)]" })
      if cfg.build.enabled {
        print("build: workspace=\(cfg.build.workspace) scheme=\(cfg.build.scheme) derivedData=\(cfg.build.derivedData)")
      }
    }
  }
}
