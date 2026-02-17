import Foundation

public struct ArchitectureValidator {
  private let rules: [Config.Rule]
  private let layerByModule: [String: Layer]

  public init(rules: [Config.Rule], layerByModule: [String: Layer]) {
    self.rules = rules
    self.layerByModule = layerByModule
  }

  public func validate(importMap: [String: Set<String>]) -> [ViolationRecord] {
    var out: [ViolationRecord] = []

    for (fromModule, imports) in importMap {
      guard let fromLayer = layerByModule[fromModule] else { continue }
      guard let rule = rules.first(where: { $0.fromLayer == fromLayer.rawValue }) else { continue }

      for imp in imports {
        guard let toLayer = layerByModule[imp] else { continue } // ignore system imports
        if let cannot = rule.cannotImportLayers, cannot.contains(toLayer.rawValue) {
          out.append(.init(
            id: "\(fromModule)->\(imp)",
            kind: "layer_violation",
            fromModule: fromModule,
            fromLayer: fromLayer.rawValue,
            toModule: imp,
            toLayer: toLayer.rawValue,
            message: "\(fromModule) (\(fromLayer.rawValue)) must not import \(imp) (\(toLayer.rawValue))"
          ))
        }
        if let can = rule.canImportLayers, !can.contains(toLayer.rawValue) {
          out.append(.init(
            id: "\(fromModule)->\(imp)",
            kind: "layer_violation",
            fromModule: fromModule,
            fromLayer: fromLayer.rawValue,
            toModule: imp,
            toLayer: toLayer.rawValue,
            message: "\(fromModule) (\(fromLayer.rawValue)) can only import layers \(can) but imports \(imp) (\(toLayer.rawValue))"
          ))
        }
      }
    }

    return out
  }
}
