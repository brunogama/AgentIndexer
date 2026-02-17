import Foundation
import IndexStoreDB

public final class IndexStoreDBProvider {
  private let db: IndexStoreDB

  public init(indexStorePath: FilePath, databasePath: FilePath, libIndexStoreDylib: String) throws {
    let lib = try IndexStoreLibrary(dylibPath: libIndexStoreDylib)
    self.db = try IndexStoreDB(
      storePath: indexStorePath.string,
      databasePath: databasePath.string,
      library: lib,
      listenToUnitEvents: false
    )
  }

  public func refresh() {
    db.pollForUnitChangesAndWait(isInitialScan: false)
  }

  public func refs(forUSR usr: String) -> [SymbolOccurrence] {
    db.occurrences(relatedToUSR: usr, roles: .all)
  }

  public func calls(forUSR usr: String) -> [SymbolOccurrence] {
    // Call sites where this symbol is called.
    // IndexStoreDB uses SymbolRole option set; ".call" is the best signal.
    db.occurrences(relatedToUSR: usr, roles: [.call])
  }

  public func canonicalOccurrences(ofName name: String) -> [SymbolOccurrence] {
    db.canonicalOccurrences(ofName: name)
  }
}
