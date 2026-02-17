import Foundation

public enum ModuleGraphBuilder {
  public static func build(packages: [ResolvedPackage], config: Config) throws -> ModuleGraph {
    let classifier = LayerClassifier(layers: config.layers)
    var modules: [ModuleInfo] = []

    for pkg in packages {
      guard let sourcesDir = pkg.sourcesDir else { continue }
      let sourcesURL = URL(fileURLWithPath: sourcesDir.string)
      let moduleDirs = try Paths.childDirectories(of: sourcesURL)

      for dir in moduleDirs {
        let name = dir.lastPathComponent
        let layer = classifier.classify(moduleName: name)
        let testsDir = pkg.testsDir?.appending("\(name)Tests")
        let testsPath = (testsDir != nil && FileManager.default.fileExists(atPath: testsDir!.string)) ? testsDir!.string : nil

        modules.append(.init(
          id: "\(pkg.rootDir.lastComponent ?? pkg.rootDir.string)::\(name)",
          package: pkg.rootDir.lastComponent ?? pkg.rootDir.string,
          name: name,
          layer: layer,
          sourceDir: dir.path,
          testsDir: testsPath
        ))
      }
    }

    let layerBy = Dictionary(uniqueKeysWithValues: modules.map { ($0.name, $0.layer) })
    return ModuleGraph(modules: modules, layerByName: layerBy)
  }
}
