import Foundation

public struct IndexPlan {
  public let affectedModules: [ModuleInfo]
}

public struct IndexPlanner {
  private let repoRoot: FilePath

  public init(repoRoot: FilePath) { self.repoRoot = repoRoot }

  public func plan(graph: ModuleGraph, clean: Bool) -> IndexPlan {
    if clean { return .init(affectedModules: graph.modules) }
    let changed = Git.changedFiles(repoRoot: repoRoot)
    if changed.isEmpty { return .init(affectedModules: []) }

    func hit(_ m: ModuleInfo) -> Bool {
      let srcRel = Paths.relativePath(from: repoRoot.string, to: m.sourceDir)
      let tstRel = m.testsDir.map { Paths.relativePath(from: repoRoot.string, to: $0) }
      return changed.contains(where: { $0.hasPrefix(srcRel) || (tstRel != nil && $0.hasPrefix(tstRel!)) })
    }

    return .init(affectedModules: graph.modules.filter(hit))
  }
}
