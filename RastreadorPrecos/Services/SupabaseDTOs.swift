import Foundation

enum ContractValidator {
    private static func matchesStoreHost(_ host: String, store: Store) -> Bool {
        switch store {
        case .kabum:
            return host == "kabum.com.br" || host == "www.kabum.com.br"
        }
    }

    static func validateURL(_ raw: String, store: Store? = nil) throws -> URL {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              url.scheme?.lowercased() == "https",
              let rawHost = url.host?.lowercased(),
              !rawHost.isEmpty else {
            throw ContractValidationError.invalidURL(raw)
        }
        if let store, !matchesStoreHost(rawHost, store: store) {
            throw ContractValidationError.invalidURL(raw)
        }
        return url
    }

    static func validateURL(_ url: URL, store: Store? = nil) throws -> URL {
        try validateURL(url.absoluteString, store: store)
    }

    static func validateStore(_ raw: String) throws -> Store {
        guard let store = Store(rawValue: raw.lowercased()) else {
            throw ContractValidationError.unsupportedStore(raw)
        }
        return store
    }

    static func validateTargetPrice(_ cents: Int) throws -> Int {
        guard cents > 0 else {
            throw ContractValidationError.nonPositiveTargetPrice(cents)
        }
        return cents
    }

    static func validateNonNegativePrice(_ cents: Int) throws -> Int {
        guard cents >= 0 else {
            throw ContractValidationError.negativePrice(cents)
        }
        return cents
    }

    static func validateCurrency(_ raw: String) throws -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let isThreeASCIILetters = trimmed.count == 3 && trimmed.utf8.allSatisfy { byte in
            (65...90).contains(byte) || (97...122).contains(byte)
        }
        guard isThreeASCIILetters else {
            throw ContractValidationError.invalidCurrency(raw)
        }
        return trimmed.uppercased()
    }

    static func parseISO8601Date(_ raw: String) throws -> Date {
        let withFractional = ISO8601DateFormatter()
        withFractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = withFractional.date(from: raw) {
            return date
        }

        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        if let date = standard.date(from: raw) {
            return date
        }

        throw ContractValidationError.invalidDate(raw)
    }
}

struct ProductDTO: Decodable, Sendable {
    let id: UUID
    let userID: UUID
    let url: String
    let store: String
    let targetPriceCents: Int
    let title: String?
    let active: Bool
    let lastAlertedAt: String?
    let lastAlertedPriceCents: Int?
    let createdAt: String
    let updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case url
        case store
        case targetPriceCents = "target_price_cents"
        case title
        case active
        case lastAlertedAt = "last_alerted_at"
        case lastAlertedPriceCents = "last_alerted_price_cents"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    func toDomain() throws -> Product {
        let validatedStore = try ContractValidator.validateStore(store)
        let validatedURL = try ContractValidator.validateURL(url, store: validatedStore)
        let validatedTarget = try ContractValidator.validateTargetPrice(targetPriceCents)
        let validatedLastAlertedPrice = try lastAlertedPriceCents.map {
            try ContractValidator.validateNonNegativePrice($0)
        }
        let parsedLastAlertedAt = try lastAlertedAt.map {
            try ContractValidator.parseISO8601Date($0)
        }
        let parsedCreatedAt = try ContractValidator.parseISO8601Date(createdAt)
        let parsedUpdatedAt = try ContractValidator.parseISO8601Date(updatedAt)

        return Product(
            id: id,
            userID: userID,
            url: validatedURL,
            store: validatedStore,
            targetPriceCents: validatedTarget,
            title: title,
            active: active,
            lastAlertedAt: parsedLastAlertedAt,
            lastAlertedPriceCents: validatedLastAlertedPrice,
            createdAt: parsedCreatedAt,
            updatedAt: parsedUpdatedAt
        )
    }
}

struct ProductWithLastPriceDTO: Decodable, Sendable {
    let id: UUID
    let userID: UUID
    let url: String
    let store: String
    let targetPriceCents: Int
    let title: String?
    let active: Bool
    let lastAlertedAt: String?
    let lastAlertedPriceCents: Int?
    let createdAt: String
    let updatedAt: String
    let lastPriceCents: Int?
    let lastPriceCurrency: String?
    let lastPriceAvailable: Bool?
    let lastCollectedAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case url
        case store
        case targetPriceCents = "target_price_cents"
        case title
        case active
        case lastAlertedAt = "last_alerted_at"
        case lastAlertedPriceCents = "last_alerted_price_cents"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case lastPriceCents = "last_price_cents"
        case lastPriceCurrency = "last_price_currency"
        case lastPriceAvailable = "last_price_available"
        case lastCollectedAt = "last_collected_at"
    }

    func toDomain() throws -> ProductWithLastPrice {
        let validatedStore = try ContractValidator.validateStore(store)
        let validatedURL = try ContractValidator.validateURL(url, store: validatedStore)
        let validatedTarget = try ContractValidator.validateTargetPrice(targetPriceCents)
        let validatedLastAlertedPrice = try lastAlertedPriceCents.map {
            try ContractValidator.validateNonNegativePrice($0)
        }
        let parsedLastAlertedAt = try lastAlertedAt.map {
            try ContractValidator.parseISO8601Date($0)
        }
        let parsedCreatedAt = try ContractValidator.parseISO8601Date(createdAt)
        let parsedUpdatedAt = try ContractValidator.parseISO8601Date(updatedAt)

        let presentLastFields = [
            lastPriceCents != nil,
            lastPriceCurrency != nil,
            lastPriceAvailable != nil,
            lastCollectedAt != nil
        ].filter { $0 }.count
        guard presentLastFields == 0 || presentLastFields == 4 else {
            throw ContractValidationError.inconsistentLastPriceSnapshot
        }
        let validatedLastPrice = try lastPriceCents.map {
            try ContractValidator.validateNonNegativePrice($0)
        }
        let validatedLastCurrency = try lastPriceCurrency.map {
            try ContractValidator.validateCurrency($0)
        }
        let parsedLastCollectedAt = try lastCollectedAt.map {
            try ContractValidator.parseISO8601Date($0)
        }

        return ProductWithLastPrice(
            id: id,
            userID: userID,
            url: validatedURL,
            store: validatedStore,
            targetPriceCents: validatedTarget,
            title: title,
            active: active,
            lastAlertedAt: parsedLastAlertedAt,
            lastAlertedPriceCents: validatedLastAlertedPrice,
            createdAt: parsedCreatedAt,
            updatedAt: parsedUpdatedAt,
            lastPriceCents: validatedLastPrice,
            lastPriceCurrency: validatedLastCurrency,
            lastPriceAvailable: lastPriceAvailable,
            lastCollectedAt: parsedLastCollectedAt
        )
    }
}

struct PriceHistoryEntryDTO: Decodable, Sendable {
    let id: UUID
    let productID: UUID
    let priceCents: Int
    let currency: String
    let available: Bool
    let collectedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case productID = "product_id"
        case priceCents = "price_cents"
        case currency
        case available
        case collectedAt = "collected_at"
    }

    func toDomain() throws -> PriceHistoryEntry {
        let validatedPrice = try ContractValidator.validateNonNegativePrice(priceCents)
        let validatedCurrency = try ContractValidator.validateCurrency(currency)
        let parsedCollectedAt = try ContractValidator.parseISO8601Date(collectedAt)

        return PriceHistoryEntry(
            id: id,
            productID: productID,
            priceCents: validatedPrice,
            currency: validatedCurrency,
            available: available,
            collectedAt: parsedCollectedAt
        )
    }
}

struct CreateProductRequestDTO: Encodable, Sendable {
    let userID: UUID
    let url: String
    let store: String
    let targetPriceCents: Int
    let title: String?

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case url
        case store
        case targetPriceCents = "target_price_cents"
        case title
    }
}

struct UpdateTargetPriceRequestDTO: Encodable, Sendable {
    let targetPriceCents: Int

    enum CodingKeys: String, CodingKey {
        case targetPriceCents = "target_price_cents"
    }
}
