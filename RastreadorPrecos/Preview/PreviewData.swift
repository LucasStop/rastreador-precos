#if DEBUG
import Foundation

/// Dados e fakes para previews e testes de UI. Nunca tocam o Supabase.
enum PreviewData {
    static func dependencies(signedIn: Bool = true) -> AppDependencies {
        AppDependencies(auth: PreviewAuth(signedIn: signedIn), repository: PreviewRepository())
    }

    static let belowTarget = product(
        "11111111-1111-1111-1111-111111111111", "Placa de Vídeo RTX 5070 12GB", target: 379_900, last: 364_990
    )
    static let aboveTarget = product(
        "22222222-2222-2222-2222-222222222222", "SSD Kingston NV3 1TB NVMe", target: 39_900, last: 45_999
    )
    static let pending = product(
        "33333333-3333-3333-3333-333333333333", "Teclado Mecânico Redragon Kumara", target: 17_990, last: nil
    )

    static let history: [PriceHistoryEntry] = [419_900, 409_900, 399_900, 389_900, 374_990, 369_990, 364_990]
        .enumerated()
        .map { index, cents in
            PriceHistoryEntry(
                id: UUID(), productID: belowTarget.id, priceCents: cents, currency: "BRL", available: true,
                collectedAt: Date().addingTimeInterval(-Double(6 - index) * 86_400 * 4)
            )
        }

    private static func product(_ id: String, _ title: String, target: Int, last: Int?) -> ProductWithLastPrice {
        ProductWithLastPrice(
            id: UUID(uuidString: id) ?? UUID(), userID: UUID(),
            url: URL(string: "https://www.kabum.com.br/produto/123456/exemplo") ?? URL(filePath: "/"),
            store: .kabum, targetPriceCents: target, title: title, active: true, lastAlertedAt: nil,
            lastAlertedPriceCents: nil, createdAt: Date(), updatedAt: Date(), lastPriceCents: last,
            lastPriceCurrency: last == nil ? nil : "BRL", lastPriceAvailable: last == nil ? nil : true,
            lastCollectedAt: last == nil ? nil : Date().addingTimeInterval(-7200)
        )
    }
}

struct PreviewAuth: AuthServicing {
    var signedIn = true
    var rejectsSignIn = false

    func currentUserID() async throws -> UUID {
        guard signedIn else { throw RepositoryError.unauthenticated }
        return UUID()
    }

    func signIn(email: String, password: String) async throws -> UUID {
        if rejectsSignIn { throw RepositoryError.unauthenticated }
        return UUID()
    }

    func signOut() async throws {}
}

actor PreviewRepository: ProductRepository {
    private var products: [ProductWithLastPrice]
    private let history: [PriceHistoryEntry]
    private let failure: RepositoryError?
    private let isSlow: Bool

    init(
        products: [ProductWithLastPrice] = [PreviewData.belowTarget, PreviewData.aboveTarget, PreviewData.pending],
        history: [PriceHistoryEntry] = PreviewData.history,
        failure: RepositoryError? = nil,
        isSlow: Bool = false
    ) {
        self.isSlow = isSlow
        self.products = products
        self.history = history
        self.failure = failure
    }

    func fetchProductsWithLastPrice() async throws -> [ProductWithLastPrice] {
        if isSlow { try await Task.sleep(for: .seconds(3600)) }
        if let failure { throw failure }
        return products
    }

    func fetchPriceHistory(productID: UUID) async throws -> [PriceHistoryEntry] {
        if let failure { throw failure }
        return history
    }

    func createProduct(_ input: CreateProductInput) async throws -> Product {
        if let failure { throw failure }
        let created = ProductWithLastPrice(
            id: UUID(), userID: UUID(), url: input.url, store: input.store,
            targetPriceCents: input.targetPriceCents, title: "Produto novo", active: true, lastAlertedAt: nil,
            lastAlertedPriceCents: nil, createdAt: Date(), updatedAt: Date(), lastPriceCents: nil,
            lastPriceCurrency: nil, lastPriceAvailable: nil, lastCollectedAt: nil
        )
        products.insert(created, at: 0)
        return product(from: created)
    }

    func updateTargetPrice(productID: UUID, targetPriceCents: Int) async throws -> Product {
        if let failure { throw failure }
        guard let index = products.firstIndex(where: { $0.id == productID }) else { throw RepositoryError.notFound }
        products[index] = products[index].replacingTarget(targetPriceCents)
        return product(from: products[index])
    }

    func deleteProduct(productID: UUID) async throws {
        if let failure { throw failure }
        products.removeAll { $0.id == productID }
    }

    private func product(from view: ProductWithLastPrice) -> Product {
        Product(
            id: view.id, userID: view.userID, url: view.url, store: view.store,
            targetPriceCents: view.targetPriceCents, title: view.title, active: view.active,
            lastAlertedAt: view.lastAlertedAt, lastAlertedPriceCents: view.lastAlertedPriceCents,
            createdAt: view.createdAt, updatedAt: view.updatedAt
        )
    }
}
#endif
