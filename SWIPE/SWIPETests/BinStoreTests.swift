import XCTest
@testable import SWIPE

final class BinStoreTests: XCTestCase {

    func testMoveToBinAndRestore() {
        // Start with three photos, none in bin
        var store = BinStore(allIDs: ["A", "B", "C"])

        // Move B into the bin
        store.moveToBin("B")

        XCTAssertEqual(store.binIDs, ["B"], "B should be in the bin after moveToBin")
        XCTAssertEqual(store.allIDs, ["A", "B", "C"], "allIDs should not change when moving to bin")

        // Restore B from the bin
        store.restore(["B"])

        XCTAssertTrue(store.binIDs.isEmpty, "Bin should be empty after restoring B")
        XCTAssertEqual(store.allIDs, ["A", "B", "C"], "allIDs should still contain all original IDs")
    }

    func testDeleteRemovesFromAllPhotosAndBin() {
        // Start with three photos
        var store = BinStore(allIDs: ["A", "B", "C"])

        // Move A and C into bin
        store.moveToBin("A")
        store.moveToBin("C")

        XCTAssertEqual(Set(store.binIDs), Set(["A", "C"]),
                       "Bin should contain A and C after moving them")

        // Permanently delete A
        store.delete(["A"])

        // A should be gone from both allIDs and binIDs
        XCTAssertFalse(store.allIDs.contains("A"), "A should be removed from allIDs after delete")
        XCTAssertFalse(store.binIDs.contains("A"), "A should be removed from binIDs after delete")

        // B and C should still be present appropriately
        XCTAssertTrue(store.allIDs.contains("B"), "B should still be in allIDs")
        XCTAssertTrue(store.allIDs.contains("C"), "C should still be in allIDs")
        XCTAssertTrue(store.binIDs.contains("C"), "C should still be in the bin")
    }
}


// run command + U
