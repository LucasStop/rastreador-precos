@testable import RastreadorPrecos
import Testing

@MainActor
struct ProductListViewModelTests {
    @Test func showsProductsEmptyAndError() async {
        let loaded = ProductListViewModel(repository: PreviewRepository(products: [PreviewData.belowTarget]))
        await loaded.load()
        #expect(loaded.state == .loaded([PreviewData.belowTarget]))

        let empty = ProductListViewModel(repository: PreviewRepository(products: []))
        await empty.load()
        #expect(empty.state == .empty)

        let failed = ProductListViewModel(repository: PreviewRepository(failure: .networkFailure("offline")))
        await failed.load()
        #expect(failed.state == .failed(RepositoryError.networkFailure("").userMessage))
    }

    @Test func expiredSessionAsksForLogin() async {
        var expired = false
        let model = ProductListViewModel(repository: PreviewRepository(failure: .unauthenticated)) { expired = true }
        await model.load()
        #expect(expired)
    }

    @Test func belowTargetFollowsCollectorRule() {
        #expect(PreviewData.belowTarget.isBelowTarget)
        #expect(!PreviewData.aboveTarget.isBelowTarget)
        #expect(!PreviewData.pending.isBelowTarget)
        #expect(PreviewData.belowTarget.replacingTarget(364_990).isBelowTarget)
    }
}
