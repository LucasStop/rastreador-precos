import Foundation

enum Store: String, Codable, Equatable, Sendable, CaseIterable {
    case kabum
}

enum ContractValidationError: Error, Equatable, Sendable {
    case invalidURL(String)
    case unsupportedStore(String)
    case nonPositiveTargetPrice(Int)
    case negativePrice(Int)
    case invalidCurrency(String)
    case invalidDate(String)
    case inconsistentLastPriceSnapshot
}

enum RepositoryError: Error, Equatable, Sendable {
    case unauthenticated
    case forbidden
    case notFound
    case duplicateProductURL
    case validationFailed(ContractValidationError)
    case rateLimited
    case serverError(statusCode: Int?)
    case networkFailure(String)
    case unexpected(String)
}

struct Product: Identifiable, Equatable, Sendable {
    let id: UUID
    let userID: UUID
    let url: URL
    let store: Store
    let targetPriceCents: Int
    let title: String?
    let active: Bool
    let lastAlertedAt: Date?
    let lastAlertedPriceCents: Int?
    let createdAt: Date
    let updatedAt: Date
}

struct ProductWithLastPrice: Identifiable, Equatable, Sendable {
    let id: UUID
    let userID: UUID
    let url: URL
    let store: Store
    let targetPriceCents: Int
    let title: String?
    let active: Bool
    let lastAlertedAt: Date?
    let lastAlertedPriceCents: Int?
    let createdAt: Date
    let updatedAt: Date
    let lastPriceCents: Int?
    let lastPriceCurrency: String?
    let lastPriceAvailable: Bool?
    let lastCollectedAt: Date?
}

struct PriceHistoryEntry: Identifiable, Equatable, Sendable {
    let id: UUID
    let productID: UUID
    let priceCents: Int
    let currency: String
    let available: Bool
    let collectedAt: Date
}

struct CreateProductInput: Equatable, Sendable {
    let url: URL
    let store: Store
    let targetPriceCents: Int
    let title: String?

    init(url: URL, store: Store = .kabum, targetPriceCents: Int, title: String? = nil) {
        self.url = url
        self.store = store
        self.targetPriceCents = targetPriceCents
        self.title = title
    }
}
