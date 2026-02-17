import Foundation
import SwiftSyntax
import SwiftParser

public enum CallerSpanBuilder {
  public static func buildCallersByFile(files: [URL], moduleName: String) -> [String: [SwiftSyntaxSymbolIndexer.CallerSpan]] {
    var map: [String: [SwiftSyntaxSymbolIndexer.CallerSpan]] = [:]
    for f in files {
      guard let src = try? String(contentsOf: f, encoding: .utf8) else { continue }
      let tree = Parser.parse(source: src)
      let converter = SourceLocationConverter(fileName: f.path, tree: tree)

      let collector = Collector(module: moduleName, file: f.path, converter: converter)
      let callers = collector.collect(in: tree)
      if !callers.isEmpty {
        map[f.path, default: []].append(contentsOf: callers)
      }
    }
    return map
  }

  private final class Collector: SyntaxVisitor {
    private let module: String
    private let file: String
    private let converter: SourceLocationConverter
    private var out: [SwiftSyntaxSymbolIndexer.CallerSpan] = []

    init(module: String, file: String, converter: SourceLocationConverter) {
      self.module = module
      self.file = file
      self.converter = converter
      super.init(viewMode: .sourceAccurate)
    }

    func collect(in node: SourceFileSyntax) -> [SwiftSyntaxSymbolIndexer.CallerSpan] {
      walk(node)
      return out
    }

    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
      let start = converter.location(for: node.positionAfterSkippingLeadingTrivia).line
      let end = converter.location(for: node.endPositionBeforeTrailingTrivia).line
      let sig = node.signature.description
      let id = "\(module).\(node.name.text)\(sig.hashStringSuffix())"
      out.append(.init(callerId: id, callerName: node.name.text, lineStart: start, lineEnd: end))
      return .skipChildren
    }

    override func visit(_ node: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
      let start = converter.location(for: node.positionAfterSkippingLeadingTrivia).line
      let end = converter.location(for: node.endPositionBeforeTrailingTrivia).line
      let sig = node.signature.description
      let id = "\(module).init\(sig.hashStringSuffix())"
      out.append(.init(callerId: id, callerName: "init", lineStart: start, lineEnd: end))
      return .skipChildren
    }
  }
}

private extension String {
  func hashStringSuffix() -> String {
    let h = self.unicodeScalars.reduce(UInt64(1469598103934665603)) { acc, s in
      (acc ^ UInt64(s.value)) &* 1099511628211
    }
    return "_\(String(h, radix: 16))"
  }
}
