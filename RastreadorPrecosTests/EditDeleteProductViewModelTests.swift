@testable import RastreadorPrecos
import Testing

@MainActor
struct EditDeleteProductViewModelTests {
    @Test func editsTargetPrice() async throws {
        let repository = PreviewRepository(products: [PreviewData.aboveTarget])
        let form = ProductFormViewModel(repository: repository, editing: PreviewData.aboveTarget)
        form.priceText = "500"

        #expect(await form.save() == 50_000)
        #expect(try await repository.fetchProductsWithLastPrice().first?.targetPriceCents == 50_000)
    }

    @Test func removesProduct() async throws {
        let repository = PreviewRepository(products: [PreviewData.aboveTarget])
        let model = ProductDetailViewModel(product: PreviewData.aboveTarget, repository: repository)

        #expect(await model.remove())
        #expect(try await repository.fetchProductsWithLastPrice().isEmpty)
    }

    @Test func keepsScreenOpenWhenRemovalFails() async {
        let repository = PreviewRepository(failure: .networkFailure("offline"))
        let model = ProductDetailViewModel(product: PreviewData.aboveTarget, repository: repository)

        #expect(await model.remove() == false)
        #expect(model.removalError != nil)
    }
}
