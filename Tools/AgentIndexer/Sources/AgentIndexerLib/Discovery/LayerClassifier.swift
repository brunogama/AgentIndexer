import Foundation

public struct LayerClassifier {
  private let ui: [String]
  private let domain: [String]
  private let services: [String]

  public init(layers: Config.Layers) {
    self.ui = layers.uiSuffixes
    self.domain = layers.domainSuffixes
    self.services = layers.servicesSuffixes
  }

  public func classify(moduleName: String) -> Layer {
    if ui.contains(where: moduleName.hasSuffix) { return .ui }
    if domain.contains(where: moduleName.hasSuffix) { return .domain }
    if services.contains(where: moduleName.hasSuffix) { return .services }
    return .unknown
  }
}
