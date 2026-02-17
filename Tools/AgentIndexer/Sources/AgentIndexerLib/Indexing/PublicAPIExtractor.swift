import Foundation

public enum PublicAPIExtractor {
  public static func extract(from symbols: [SymbolRecord]) -> [PublicAPISymbol] {
    symbols.compactMap { s in
      guard s.access == "public" || s.access == "open" else { return nil }
      return PublicAPISymbol(id: s.id, module: s.module, package: s.package, signature: s.signature, path: s.path)
    }
  }
}
