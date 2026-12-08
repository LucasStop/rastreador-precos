import Foundation
import Observation

enum HistoryRange: String, CaseIterable, Identifiable {
    case week = "7 dias"
    case month = "30 dias"
    case quarter = "90 dias"
    case all = "Tudo"

    var id: String { rawValue }

    var days: Int? {
        switch self {
        case .week: 7
        case .month: 30
        case .quarter: 90
        case .all: nil
        }
    }
}

@MainActor
@Observable
final class ProductDetailViewModel {
    enum State: Equatable {
        case loading
        case empty
        case loaded([PriceHistoryEntry])
        case failed(String)
    }

    private(set) var product: ProductWithLastPrice
    private(set) var state: State = .loading
    private(set) var removalError: String?
    var range: HistoryRange = .month

    let repository: any ProductRepository
    private let now: @Sendable () -> Date

    init(
        product: ProductWithLastPrice,
        repository: any ProductRepository,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.product = product
        self.repository = repository
        self.now = now
    }

    func load() async {
        do {
            let entries = try await repository.fetchPriceHistory(productID: product.id)
            state = entries.isEmpty ? .empty : .loaded(entries)
        } catch {
            state = .failed(userMessage(for: error))
        }
    }

    private var history: [PriceHistoryEntry] {
        if case .loaded(let entries) = state { return entries }
        return []
    }

    var visibleHistory: [PriceHistoryEntry] {
        guard let days = range.days else { return history }
        let start = now().addingTimeInterval(-Double(days) * 86_400)
        return history.filter { $0.collectedAt >= start }
    }

    var lowestPriceCents: Int? {
        history.filter(\.available).map(\.priceCents).min()
    }

    /// "−R$ 149,10 do alvo · −8% em 30 dias"
    var summary: String? {
        guard let price = product.lastPriceCents else { return nil }
        let difference = price - product.targetPriceCents
        var parts = [difference == 0 ? "no alvo" : "\(signed(difference))\(Money.format(abs(difference))) do alvo"]
        if let first = visibleHistory.first?.priceCents, first > 0, visibleHistory.count > 1 {
            let percent = Int((Double(price - first) / Double(first) * 100).rounded())
            let period = range.days == nil ? "no período todo" : "em \(range.rawValue)"
            parts.append("\(signed(percent))\(abs(percent))% \(period)")
        }
        return parts.joined(separator: " · ")
    }

    private func signed(_ value: Int) -> String {
        value > 0 ? "+" : value < 0 ? "−" : ""
    }

    func targetChanged(to cents: Int) {
        product = product.replacingTarget(cents)
    }

    /// Remove o produto; devolve true quando a tela deve ser fechada.
    func remove() async -> Bool {
        removalError = nil
        do {
            try await repository.deleteProduct(productID: product.id)
            return true
        } catch {
            removalError = userMessage(for: error)
            return false
        }
    }
}
