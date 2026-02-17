import Foundation

public struct ResolvedPackage: Sendable, Hashable {
  public let manifestPath: FilePath
  public let rootDir: FilePath
  public let sourcesDir: FilePath?
  public let testsDir: FilePath?
}

public final class PackageResolver {
  private let repoRoot: FilePath
  private let fm = FileManager.default

  public init(repoRoot: FilePath) { self.repoRoot = repoRoot }

  public func resolve(inputs: [String]) throws -> [ResolvedPackage] {
    guard !inputs.isEmpty else {
      throw NSError(domain: "AgentIndexer", code: 1, userInfo: [NSLocalizedDescriptionKey: "No packages provided. Use --packages or set config.packages."])
    }

    var manifests = Set<FilePath>()
    for raw in inputs {
      let p = repoRoot.appending(raw)
      if p.lastComponent == "Package.swift" {
        manifests.insert(p)
        continue
      }

      // directory root -> Package.swift
      if directoryExists(p.string) {
        let cand = p.appending("Package.swift")
        if fileExists(cand.string) { manifests.insert(cand); continue }
      }

      // Sources/* path -> walk up
      if fileExists(p.string) || directoryExists(p.string) {
        if let found = findNearestManifest(startingAt: p) {
          manifests.insert(found); continue
        }
      }
    }

    if manifests.isEmpty {
      throw NSError(domain: "AgentIndexer", code: 1, userInfo: [NSLocalizedDescriptionKey: "No Package.swift resolved from inputs."])
    }

    return manifests.map { m in
      let root = m.deletingLastComponent()
      let s = root.appending("Sources")
      let t = root.appending("Tests")
      return ResolvedPackage(
        manifestPath: m,
        rootDir: root,
        sourcesDir: directoryExists(s.string) ? s : nil,
        testsDir: directoryExists(t.string) ? t : nil
      )
    }.sorted { $0.rootDir.string < $1.rootDir.string }
  }

  private func findNearestManifest(startingAt path: FilePath) -> FilePath? {
    var cur = path
    if !directoryExists(cur.string) {
      cur = cur.deletingLastComponent()
    }
    while cur.string != repoRoot.string && cur.string != "/" {
      let cand = cur.appending("Package.swift")
      if fileExists(cand.string) { return cand }
      cur = cur.deletingLastComponent()
    }
    let rootCand = repoRoot.appending("Package.swift")
    return fileExists(rootCand.string) ? rootCand : nil
  }

  private func fileExists(_ path: String) -> Bool { fm.fileExists(atPath: path) }
  private func directoryExists(_ path: String) -> Bool {
    var isDir: ObjCBool = false
    return fm.fileExists(atPath: path, isDirectory: &isDir) && isDir.boolValue
  }
}
