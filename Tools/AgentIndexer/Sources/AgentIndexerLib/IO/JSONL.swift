import Foundation

public enum JSONL {
  public static func encode<T: Encodable>(_ items: [T]) -> Data {
    var out = Data()
    let e = JSONEncoder()
    e.outputFormatting = [.withoutEscapingSlashes]
    for item in items {
      if let line = try? e.encode(item) {
        out.append(line)
        out.append(0x0A)
      }
    }
    return out
  }

  public static func decode<T: Decodable>(_ data: Data, as: T.Type) throws -> [T] {
    let lines = data.split(separator: 0x0A)
    let d = JSONDecoder()
    return try lines.map { try d.decode(T.self, from: Data($0)) }
  }
}

public final class JSONLWriter {
  private let handle: FileHandle

  public init(path: FilePath) throws {
    let url = URL(fileURLWithPath: path.string)
    FileManager.default.createFile(atPath: path.string, contents: nil)
    self.handle = try FileHandle(forWritingTo: url)
  }

  public func write<T: Encodable>(_ item: T) throws {
    let e = JSONEncoder()
    e.outputFormatting = [.withoutEscapingSlashes]
    let data = try e.encode(item)
    try handle.write(contentsOf: data)
    try handle.write(contentsOf: Data([0x0A]))
  }

  public func close() throws {
    try handle.close()
  }
}
