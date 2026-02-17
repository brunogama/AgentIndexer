import Foundation

public enum SourceKittenDocIndexer {
  public static func run(repoRoot: FilePath, cfg: Config, out: FilePath) throws {
    guard cfg.sourcekitten.enabled else { return }

    let tool = cfg.sourcekitten.toolPath
    // The most reliable mode in your setup is passing through xcodebuild arguments.
    // Example: sourcekitten doc -- -workspace ... -scheme ... -configuration ...
    var args: [String] = [tool, cfg.sourcekitten.mode, "--"]
    args.append(contentsOf: cfg.sourcekitten.extraArgs)

    let r = try ProcessRunner.run(args, cwd: repoRoot)
    if r.exitCode != 0 {
      throw NSError(domain: "AgentIndexer", code: 3, userInfo: [NSLocalizedDescriptionKey: "sourcekitten failed:\n\(r.stderr)"])
    }

    // Store as jsonl with one record to keep things streamable.
    let record = ["id": "sourcekitten_doc", "payload": r.stdout]
    let writer = try JSONLWriter(path: out)
    try writer.write(record)
    try writer.close()
  }
}
