import Foundation

public struct FilePath: Hashable, Sendable {
  public let string: String

  public init(_ string: String) {
    self.string = (string as NSString).standardizingPath
  }

  public static func absolute(_ path: String) -> FilePath {
    let u = URL(fileURLWithPath: path).standardizedFileURL
    return FilePath(u.path)
  }

  public func appending(_ component: String) -> FilePath {
    FilePath((string as NSString).appendingPathComponent(component))
  }

  public func deletingLastComponent() -> FilePath {
    FilePath((string as NSString).deletingLastPathComponent)
  }

  public var lastComponent: String? {
    (string as NSString).lastPathComponent
  }

  public var `extension`: String {
    (string as NSString).pathExtension
  }

  public func exists() -> Bool {
    FileManager.default.fileExists(atPath: string)
  }
}
