import Foundation

public enum IndexStoreLocator {
  public static func findIndexStore(derivedData: FilePath) -> FilePath? {
    let a = derivedData.appending("Index").appending("DataStore")
    let b = derivedData.appending("Index.noindex").appending("DataStore")
    if a.exists() { return a }
    if b.exists() { return b }
    return nil
  }
}
