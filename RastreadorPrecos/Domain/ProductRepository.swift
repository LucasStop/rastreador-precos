import Foundation

protocol AuthServicing: Sendable {
    func currentUserID() async throws -> UUID
    func signIn(email: String, password: String) async throws -> UUID
    func signOut() async throws
}

protocol ProductRepository: Sendable {
    func fetchProductsWithLastPrice() async throws -> [ProductWithLastPrice]
    func fetchPriceHistory(productID: UUID) async throws -> [PriceHistoryEntry]
    func createProduct(_ input: CreateProductInput) async throws -> Product
    func updateTargetPrice(productID: UUID, targetPriceCents: Int) async throws -> Product
    func deleteProduct(productID: UUID) async throws
}
