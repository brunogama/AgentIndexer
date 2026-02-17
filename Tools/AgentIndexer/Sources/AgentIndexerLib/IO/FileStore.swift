import Foundation

public final class FileStore {
  private let root: FilePath

  public init(root: FilePath) throws {
    self.root = root
    try FileManager.default.createDirectory(atPath: root.string, withIntermediateDirectories: true)
  }

  public func writeJSON<T: Encodable>(_ value: T, name: String) throws {
    let url = URL(fileURLWithPath: root.appending(name).string)
    let e = JSONEncoder()
    e.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    let data = try e.encode(value)
    try data.write(to: url, options: .atomic)
  }

  public func readJSON<T: Decodable>(_ name: String, as: T.Type) throws -> T {
    let url = URL(fileURLWithPath: root.appending(name).string)
    let data = try Data(contentsOf: url)
    return try JSONDecoder().decode(T.self, from: data)
  }

  public func readJSONL<T: Decodable>(_ name: String, as: T.Type) throws -> [T] {
    let path = root.appending(name)
    if !path.exists() { return [] }
    let data = try Data(contentsOf: URL(fileURLWithPath: path.string))
    return try JSONL.decode(data, as: T.self)
  }

  public func mergeJSONL<T: Codable>(_ incoming: [T], id: (T) -> String, name: String) throws {
    let existing = try readJSONL(name, as: T.self)
    var map: [String: T] = Dictionary(uniqueKeysWithValues: existing.map { (id($0), $0) })
    for v in incoming { map[id(v)] = v }
    let merged = map.values.sorted { id($0) < id($1) }
    let data = JSONL.encode(merged)
    try data.write(to: URL(fileURLWithPath: root.appending(name).string), options: .atomic)
  }

  public func appendJSONL<T: Encodable>(_ items: [T], name: String) throws {
    guard !items.isEmpty else { return }
    let p = root.appending(name)
    let url = URL(fileURLWithPath: p.string)
    if !p.exists() {
      let data = JSONL.encode(items)
      try data.write(to: url, options: .atomic)
      return
    }
    let h = try FileHandle(forWritingTo: url)
    try h.seekToEnd()
    try h.write(contentsOf: JSONL.encode(items))
    try h.close()
  }
}
