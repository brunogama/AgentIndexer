import Foundation

public struct ImportScanner {
  private let excludePaths: [String]
  public init(excludePaths: [String]) { self.excludePaths = excludePaths }

  public func scanImports(modules: [ModuleInfo], repoRoot: FilePath) throws -> [String: Set<String>] {
    var map: [String: Set<String>] = [:]
    for m in modules {
      let files = Paths.swiftFiles(under: URL(fileURLWithPath: m.sourceDir), excluding: excludePaths)
      var imports: Set<String> = []
      for f in files {
        let text = (try? String(contentsOf: f, encoding: .utf8)) ?? ""
        for line in text.split(separator: "\n") {
          let s = line.trimmingCharacters(in: .whitespaces)
          guard s.hasPrefix("import ") else { continue }
          let name = s.replacingOccurrences(of: "import ", with: "").split(separator: " ").first.map(String.init)
          if let name { imports.insert(name) }
        }
      }
      map[m.name] = imports
    }
    return map
  }
}
