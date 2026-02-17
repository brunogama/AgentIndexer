import Foundation

public enum Paths {
  public static func childDirectories(of url: URL) throws -> [URL] {
    guard FileManager.default.fileExists(atPath: url.path) else { return [] }
    let items = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])
    return try items.filter { (try $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
  }

  public static func swiftFiles(under root: URL, excluding excludes: [String]) -> [URL] {
    guard FileManager.default.fileExists(atPath: root.path) else { return [] }
    let e = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles])
    var out: [URL] = []
    while let u = e?.nextObject() as? URL {
      if u.pathExtension != "swift" { continue }
      let path = u.path
      if excludes.contains(where: { path.contains("/\($0)/") || path.hasPrefix($0) }) { continue }
      out.append(u)
    }
    return out
  }

  public static func relativePath(from root: String, to abs: String) -> String {
    let prefix = root.hasSuffix("/") ? root : root + "/"
    if abs.hasPrefix(prefix) { return String(abs.dropFirst(prefix.count)) }
    return abs
  }
}
