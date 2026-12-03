import Testing
@testable import DollyVertigoff

/// Stage 5.4 (D-110): the gallery keeps the stored order and drops takes Photos no longer has.
struct TakeOrderTests {
    private struct Item: Equatable { let id: String }

    @Test func keepsNewestFirstAndDropsMissingTakes() {
        // Photos answers in its own order and without the deleted take "b".
        let found = [Item(id: "c"), Item(id: "a")]
        let ordered = TakeOrder.ordered(identifiers: ["a", "b", "c"], found: found, id: \.id)
        #expect(ordered.map(\.id) == ["a", "c"])
    }

    @Test func showsATakeListedTwiceOnlyOnce() {
        let ordered = TakeOrder.ordered(identifiers: ["a", "a", "b"], found: [Item(id: "a"), Item(id: "b")], id: \.id)
        #expect(ordered.map(\.id) == ["a", "b"])
    }

    @Test func emptyWhenEverythingWasDeleted() {
        #expect(TakeOrder.ordered(identifiers: ["a"], found: [Item](), id: \.id).isEmpty)
    }
}

/// D-109: the selfie camera stops at the same shown zoom as the back camera.
struct ZoomCapTests {
    @Test func sameShownZoomOnASingleLensPhone() {
        // iPhone 17e: both cameras show their factor as is; the back camera stops at 6×.
        #expect(ZoomCap.matchingShownZoom(backMaximum: 6, backDisplayMultiplier: 1, displayMultiplier: 1) == 6)
    }

    @Test func convertsFromAVirtualBackCamera() {
        // A multi-lens back camera counts from the ultra wide: factor 12 is shown as 6×.
        #expect(ZoomCap.matchingShownZoom(backMaximum: 12, backDisplayMultiplier: 0.5, displayMultiplier: 1) == 6)
    }
}
