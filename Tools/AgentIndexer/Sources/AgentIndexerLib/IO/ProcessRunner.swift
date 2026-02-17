import Foundation

public struct ProcessResult: Sendable {
  public let exitCode: Int32
  public let stdout: String
  public let stderr: String
}

public enum ProcessRunner {
  public static func run(_ args: [String], cwd: FilePath) throws -> ProcessResult {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    p.arguments = args
    p.currentDirectoryURL = URL(fileURLWithPath: cwd.string)

    let out = Pipe()
    let err = Pipe()
    p.standardOutput = out
    p.standardError = err

    try p.run()
    p.waitUntilExit()

    let stdout = String(data: out.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    let stderr = String(data: err.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""

    return .init(exitCode: p.terminationStatus, stdout: stdout, stderr: stderr)
  }
}
