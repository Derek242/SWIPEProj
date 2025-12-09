import Foundation

/// Simple data-handling struct that models how photos move between "allPhotos", "bin", and "deleted"


struct BinStore {
    private(set) var allIDs: [String]
    private(set) var binIDs: [String] = []

    init(allIDs: [String]) {
        self.allIDs = allIDs
    }

    /// Move a photo into the bin (if it exists in allIDs).
    mutating func moveToBin(_ id: String) {
        guard allIDs.contains(id) else { return }
        if !binIDs.contains(id) {
            binIDs.append(id)
        }
    }

    /// Restore photos from the bin back to normal (IDs stay in allIDs).
    mutating func restore(_ ids: [String]) {
        let restoreSet = Set(ids)
        binIDs.removeAll { restoreSet.contains($0) }
    }

    /// Permanently delete photos:
    /// - removed from allIDs
    /// - removed from binIDs
    mutating func delete(_ ids: [String]) {
        let deleteSet = Set(ids)
        allIDs.removeAll { deleteSet.contains($0) }
        binIDs.removeAll { deleteSet.contains($0) }
    }
}
