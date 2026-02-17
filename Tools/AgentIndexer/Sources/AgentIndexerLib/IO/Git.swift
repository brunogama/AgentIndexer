import Foundation

public enum Git {
  public static func changedFiles(repoRoot: FilePath) -> [String] {
    guard let r = try? ProcessRunner.run(["git", "diff", "--name-only"], cwd: repoRoot), r.exitCode == 0 else { return [] }
    return r.stdout.split(separator: "\n").map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
  }
}
