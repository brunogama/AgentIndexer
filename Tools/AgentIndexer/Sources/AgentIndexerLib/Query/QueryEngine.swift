import Foundation

public struct QueryEngine {
  private let store: FileStore

  public init(repoRoot: String, out: String) throws {
    let root = FilePath.absolute(repoRoot)
    self.store = try FileStore(root: root.appending(out))
  }

  public func run(kind: AgentIndex.Query.Kind, pattern: String) throws {
    switch kind {
    case .symbol:
      let items = try store.readJSONL("symbols.jsonl", as: SymbolRecord.self)
        .filter { $0.id.contains(pattern) || $0.symbol.contains(pattern) || $0.module.contains(pattern) }
      print(JSON.pretty(items))
    case .api:
      let items = try store.readJSONL("public_api.jsonl", as: PublicAPISymbol.self)
        .filter { $0.id.contains(pattern) || $0.signature.contains(pattern) }
      print(JSON.pretty(items))
    case .refs:
      let items = try store.readJSONL("refs.jsonl", as: RefRecord.self)
        .filter { $0.name.contains(pattern) || $0.usr.contains(pattern) || $0.path.contains(pattern) }
      print(JSON.pretty(items))
    case .calls:
      let items = try store.readJSONL("calls.jsonl", as: CallEdge.self)
        .filter { $0.callerName.contains(pattern) || $0.calleeName.contains(pattern) || $0.calleeUSR.contains(pattern) }
      print(JSON.pretty(items))
    case .violations:
      let items = try store.readJSONL("violations.jsonl", as: ViolationRecord.self)
      print(JSON.pretty(items))
    case .modules:
      let graph = try store.readJSON("modules.json", as: ModuleGraph.self)
      let items = graph.modules.filter { $0.name.contains(pattern) || $0.package.contains(pattern) }
      print(JSON.pretty(items))
    }
  }
}
