@testable import RastreadorPrecos
import Testing

@MainActor
struct AddProductViewModelTests {
    @Test(arguments: [("3799", 379_900), ("3.799,00", 379_900), ("R$ 3.799,90", 379_990), ("99.5", 9_950)])
    func parsesBrazilianPrices(text: String, cents: Int) {
        #expect(Money.parseCents(text) == cents)
    }

    @Test(arguments: ["", "abc", "-5", "1,2,3"])
    func rejectsInvalidPrices(text: String) {
        #expect(Money.parseCents(text) == nil)
    }

    @Test(arguments: [1, 9_950, 379_900, 123_456_789])
    func formattedPriceCanBeSavedAgain(cents: Int) {
        #expect(Money.parseCents(Money.format(cents)) == cents)
    }

    @Test func savesValidKabumProduct() async throws {
        let repository = PreviewRepository(products: [])
        let model = ProductFormViewModel(repository: repository)
        model.urlText = "https://www.kabum.com.br/produto/123456/cadeira"
        model.priceText = "1.500,00"

        #expect(await model.save() == 150_000)
        #expect(try await repository.fetchProductsWithLastPrice().map(\.targetPriceCents) == [150_000])
    }

    @Test(arguments: [
        "https://www.pichau.com.br/produto/1",
        "https://www.kabum.com.br/",
        "http://www.kabum.com.br/produto/1"
    ])
    func rejectsOtherLinksWithoutSending(link: String) async throws {
        let repository = PreviewRepository(products: [])
        let model = ProductFormViewModel(repository: repository)
        model.urlText = link
        model.priceText = "10"

        #expect(await model.save() == nil)
        #expect(model.urlError != nil)
        #expect(try await repository.fetchProductsWithLastPrice().isEmpty)
    }

    @Test func rejectsZeroPriceWithoutSending() async throws {
        let repository = PreviewRepository(products: [])
        let model = ProductFormViewModel(repository: repository)
        model.urlText = "https://www.kabum.com.br/produto/1"
        model.priceText = "0"

        #expect(await model.save() == nil)
        #expect(model.priceError != nil)
        #expect(try await repository.fetchProductsWithLastPrice().isEmpty)
    }
}
