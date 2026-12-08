import Foundation
import Observation

@MainActor
@Observable
final class ProductListViewModel {
    enum State: Equatable {
        case loading
        case empty
        case loaded([ProductWithLastPrice])
        case failed(String)
    }

    private(set) var state: State = .loading
    let repository: any ProductRepository
    private let onSessionExpired: @MainActor () -> Void

    init(repository: any ProductRepository, onSessionExpired: @escaping @MainActor () -> Void = {}) {
        self.repository = repository
        self.onSessionExpired = onSessionExpired
    }

    func load() async {
        do {
            let products = try await repository.fetchProductsWithLastPrice()
            state = products.isEmpty ? .empty : .loaded(products)
        } catch RepositoryError.unauthenticated {
            onSessionExpired()
        } catch {
            state = .failed(userMessage(for: error))
        }
    }

    func retry() async {
        state = .loading
        await load()
    }
}
