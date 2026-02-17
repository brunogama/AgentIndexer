import Foundation

public struct Config: Codable, Sendable {
  public struct Layers: Codable, Sendable {
    public let uiSuffixes: [String]
    public let domainSuffixes: [String]
    public let servicesSuffixes: [String]
  }

  public struct Rule: Codable, Sendable {
    public let fromLayer: String
    public let cannotImportLayers: [String]?
    public let canImportLayers: [String]?
  }

  public struct Indexing: Codable, Sendable {
    public let publicOnly: Bool
    public let excludePaths: [String]
  }

  public struct Build: Codable, Sendable {
    public let enabled: Bool
    public let workspace: String
    public let scheme: String
    public let configuration: String
    public let derivedData: String
    public let destination: String
  }

  public struct IndexStore: Codable, Sendable {
    public let enabled: Bool
    public let libIndexStoreDylib: String
    public let databaseDir: String
  }

  public struct SourceKitten: Codable, Sendable {
    public let enabled: Bool
    public let toolPath: String
    public let mode: String
    public let extraArgs: [String]
  }

  public let packages: [String]
  public let layers: Layers
  public let rules: [Rule]
  public let indexing: Indexing
  public let build: Build
  public let indexstore: IndexStore
  public let sourcekitten: SourceKitten
}

public enum ConfigLoader {
  public static func load(from url: FilePath) throws -> Config {
    let data = try Data(contentsOf: URL(fileURLWithPath: url.string))
    return try JSONDecoder().decode(Config.self, from: data)
  }
}
