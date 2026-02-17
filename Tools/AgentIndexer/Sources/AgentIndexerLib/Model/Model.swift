import Foundation

public enum Layer: String, Codable, Sendable { case ui, domain, services, unknown }

public struct ModuleInfo: Codable, Sendable {
  public let id: String
  public let package: String
  public let name: String
  public let layer: Layer
  public let sourceDir: String
  public let testsDir: String?
}

public struct ModuleGraph: Codable, Sendable {
  public let modules: [ModuleInfo]
  public let layerByName: [String: Layer]
}

public struct SymbolRelationships: Codable, Sendable {
  public let conformsTo: [String]
  public let inherits: [String]
  public let members: [String]
}

public struct SymbolRecord: Codable, Sendable {
  public let id: String             // module.symbol
  public let symbol: String
  public let kind: String
  public let module: String
  public let package: String
  public let layer: String
  public let access: String
  public let signature: String
  public let path: String
  public let doc: String
  public let lineStart: Int?
  public let lineEnd: Int?
  public let relationships: SymbolRelationships
}

public struct PublicAPISymbol: Codable, Sendable {
  public let id: String
  public let module: String
  public let package: String
  public let signature: String
  public let path: String
}

public struct ViolationRecord: Codable, Sendable {
  public let id: String
  public let kind: String
  public let fromModule: String
  public let fromLayer: String
  public let toModule: String
  public let toLayer: String
  public let message: String
}

public struct DiagnosticRecord: Codable, Sendable {
  public let level: String
  public let message: String
  public let path: String
  public let module: String
}

public struct RefRecord: Codable, Sendable {
  public let id: String          // usr|roles|path|line|col
  public let usr: String
  public let name: String
  public let kind: String
  public let roles: String
  public let moduleName: String
  public let path: String
  public let line: Int
  public let column: Int

  public init(usr: String, name: String, kind: String, roles: String, moduleName: String, path: String, line: Int, column: Int) {
    self.usr = usr
    self.name = name
    self.kind = kind
    self.roles = roles
    self.moduleName = moduleName
    self.path = path
    self.line = line
    self.column = column
    self.id = "\(usr)|\(roles)|\(path)|\(line)|\(column)"
  }
}

public struct CallEdge: Codable, Sendable {
  public let id: String                 // callerId->calleeUSR@path:line:col
  public let callerId: String           // best-effort stable ID (module.symbol or USR if known)
  public let callerName: String
  public let calleeUSR: String
  public let calleeName: String
  public let path: String
  public let line: Int
  public let column: Int
}

public struct Manifest: Codable, Sendable {
  public let toolVersion: String
  public let timestamp: String
  public let packages: [String]
  public let affectedModules: [String]
  public let clean: Bool
  public let build: Config.Build
  public let indexstore: Config.IndexStore
  public let sourcekitten: Config.SourceKitten
}
