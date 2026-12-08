import Foundation
@testable import RastreadorPrecos
import Testing

@MainActor
struct PriceHistoryViewModelTests {
    @Test func filtersByRangeAndFindsLowest() async {
        let model = ProductDetailViewModel(product: PreviewData.belowTarget, repository: PreviewRepository())
        await model.load()

        model.range = .week
        #expect(model.visibleHistory.map(\.priceCents) == [369_990, 364_990])
        model.range = .all
        #expect(model.visibleHistory.count == PreviewData.history.count)
        #expect(model.lowestPriceCents == 364_990)
        #expect(model.summary?.hasPrefix("−") == true)
        #expect(model.summary?.hasSuffix("−13% no período todo") == true)
    }

    @Test func emptyHistoryWaitsForCollection() async {
        let model = ProductDetailViewModel(product: PreviewData.pending, repository: PreviewRepository(history: []))
        await model.load()
        #expect(model.state == .empty)
        #expect(model.summary == nil)
    }
}
