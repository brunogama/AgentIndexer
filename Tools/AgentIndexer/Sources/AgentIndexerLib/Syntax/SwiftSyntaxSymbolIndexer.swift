import Foundation
import SwiftSyntax
import SwiftParser

public final class SwiftSyntaxSymbolIndexer {

  public struct Result {
    public let symbols: [SymbolRecord]
    public let diagnostics: [DiagnosticRecord]
    public let callersByFile: [String: [CallerSpan]] // absolute path -> spans
  }

  public struct CallerSpan: Sendable {
    public let callerId: String
    public let callerName: String
    public let lineStart: Int
    public let lineEnd: Int
  }

  public init() {}

  public func index(modules: [ModuleInfo], excludePaths: [String]) -> Result {
    var all: [SymbolRecord] = []
    var diags: [DiagnosticRecord] = []
    var callerMap: [String: [CallerSpan]] = [:]

    for m in modules {
      let files = Paths.swiftFiles(under: URL(fileURLWithPath: m.sourceDir), excluding: excludePaths)
      for f in files {
        do {
          let src = try String(contentsOf: f, encoding: .utf8)
          let tree = Parser.parse(source: src)
          let extractor = Extractor(module: m.name, package: m.package, layer: m.layer, file: f.path)
          let r = extractor.extract(from: tree)
          all.append(contentsOf: r.symbols)
          if !r.callers.isEmpty {
            callerMap[f.path, default: []].append(contentsOf: r.callers)
          }
        } catch {
          diags.append(.init(level: "error", message: "\(error)", path: f.path, module: m.name))
        }
      }
    }

    return .init(symbols: all, diagnostics: diags, callersByFile: callerMap)
  }

  private final class Extractor: SyntaxVisitor {
    private let module: String
    private let package: String
    private let layer: Layer
    private let file: String
    private var symbols: [SymbolRecord] = []
    private var callers: [CallerSpan] = []

    init(module: String, package: String, layer: Layer, file: String) {
      self.module = module
      self.package = package
      self.layer = layer
      self.file = file
      super.init(viewMode: .sourceAccurate)
    }

    func extract(from node: SourceFileSyntax) -> (symbols: [SymbolRecord], callers: [CallerSpan]) {
      walk(node)
      return (symbols, callers)
    }

    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
      appendDecl(kind: "struct", name: node.name.text, mods: node.modifiers, leading: node.leadingTrivia, sig: node.description, pos: node.positionAfterSkippingLeadingTrivia, end: node.endPositionBeforeTrailingTrivia)
      return .skipChildren
    }

    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
      appendDecl(kind: "class", name: node.name.text, mods: node.modifiers, leading: node.leadingTrivia, sig: node.description, pos: node.positionAfterSkippingLeadingTrivia, end: node.endPositionBeforeTrailingTrivia)
      return .skipChildren
    }

    override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
      appendDecl(kind: "protocol", name: node.name.text, mods: node.modifiers, leading: node.leadingTrivia, sig: node.description, pos: node.positionAfterSkippingLeadingTrivia, end: node.endPositionBeforeTrailingTrivia)
      return .skipChildren
    }

    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
      appendDecl(kind: "enum", name: node.name.text, mods: node.modifiers, leading: node.leadingTrivia, sig: node.description, pos: node.positionAfterSkippingLeadingTrivia, end: node.endPositionBeforeTrailingTrivia)
      return .skipChildren
    }

    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
      let name = node.name.text
      let signature = node.signature.description.oneLine()
      let access = AccessLevel.from(modifiers: node.modifiers).rawValue
      let doc = (node.leadingTrivia?.docCommentText() ?? "").oneLine()
      let (ls, le) = node.lineSpan(file: file)
      let id = "\(module).\(name)\(signature.hashStringSuffix())"

      symbols.append(SymbolRecord(
        id: id,
        symbol: name,
        kind: "func",
        module: module,
        package: package,
        layer: layer.rawValue,
        access: access,
        signature: signature,
        path: file,
        doc: doc,
        lineStart: ls,
        lineEnd: le,
        relationships: .init(conformsTo: [], inherits: [], members: [])
      ))

      if let ls, let le {
        callers.append(.init(callerId: id, callerName: name, lineStart: ls, lineEnd: le))
      }
      return .skipChildren
    }

    override func visit(_ node: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
      let name = "init"
      let signature = node.signature.description.oneLine()
      let access = AccessLevel.from(modifiers: node.modifiers).rawValue
      let doc = (node.leadingTrivia?.docCommentText() ?? "").oneLine()
      let (ls, le) = node.lineSpan(file: file)
      let id = "\(module).\(name)\(signature.hashStringSuffix())"

      symbols.append(SymbolRecord(
        id: id,
        symbol: name,
        kind: "init",
        module: module,
        package: package,
        layer: layer.rawValue,
        access: access,
        signature: signature,
        path: file,
        doc: doc,
        lineStart: ls,
        lineEnd: le,
        relationships: .init(conformsTo: [], inherits: [], members: [])
      ))

      if let ls, let le {
        callers.append(.init(callerId: id, callerName: name, lineStart: ls, lineEnd: le))
      }
      return .skipChildren
    }

    private func appendDecl(kind: String, name: String, mods: DeclModifierListSyntax?, leading: Trivia?, sig: String, pos: AbsolutePosition, end: AbsolutePosition) {
      let access = AccessLevel.from(modifiers: mods).rawValue
      let doc = (leading?.docCommentText() ?? "").oneLine()
      let (ls, le) = (pos.line(file: file), end.line(file: file))
      let id = "\(module).\(name)"

      symbols.append(SymbolRecord(
        id: id,
        symbol: name,
        kind: kind,
        module: module,
        package: package,
        layer: layer.rawValue,
        access: access,
        signature: sig.oneLine(),
        path: file,
        doc: doc,
        lineStart: ls,
        lineEnd: le,
        relationships: .init(conformsTo: [], inherits: [], members: [])
      ))
    }
  }
}

private enum AccessLevel: String {
  case `public`, `internal`, `fileprivate`, `private`, `open`
  static func from(modifiers: DeclModifierListSyntax?) -> AccessLevel {
    guard let modifiers else { return .internal }
    let m = Set(modifiers.map { $0.name.text })
    if m.contains("open") { return .open }
    if m.contains("public") { return .public }
    if m.contains("private") { return .private }
    if m.contains("fileprivate") { return .fileprivate }
    return .internal
  }
}

private extension Trivia {
  func docCommentText() -> String {
    compactMap { piece -> String? in
      switch piece {
      case .docLineComment(let t):
        return t.replacingOccurrences(of: "///", with: "").trimmingCharacters(in: .whitespaces)
      case .docBlockComment(let t):
        return t
      default:
        return nil
      }
    }.joined(separator: "\n")
  }
}

private extension AbsolutePosition {
  func line(file: String) -> Int? {
    // SwiftSyntax doesn't expose line mapping without a SourceLocationConverter.
    // We compute it in indexing via converter per file; this fallback returns nil.
    return nil
  }
}

private extension SyntaxProtocol {
  func lineSpan(file: String) -> (Int?, Int?) {
    // Accurate spans computed in CallGraph builder using a SourceLocationConverter.
    return (nil, nil)
  }
}

private extension String {
  func oneLine() -> String {
    replacingOccurrences(of: "\n", with: " ")
      .replacingOccurrences(of: "\t", with: " ")
      .replacingOccurrences(of: "  ", with: " ")
      .trimmingCharacters(in: .whitespacesAndNewlines)
  }
  func hashStringSuffix() -> String {
    let h = self.unicodeScalars.reduce(UInt64(1469598103934665603)) { acc, s in
      (acc ^ UInt64(s.value)) &* 1099511628211
    }
    return "_\(String(h, radix: 16))"
  }
}
