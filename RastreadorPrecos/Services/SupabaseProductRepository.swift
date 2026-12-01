import Foundation
import OSLog
import Supabase

struct SupabaseProductRepository: ProductRepository {
    private enum Table {
        static let products = "products"
        static let productsWithLastPrice = "products_with_last_price"
        static let priceHistory = "price_history"
    }

    private let client: SupabaseClient
    private let auth: any AuthServicing
    private let logger = Logger(subsystem: "br.com.lucasstopinski.RastreadorPrecos", category: "Supabase")

    init(client: SupabaseClient, auth: any AuthServicing) {
        self.client = client
        self.auth = auth
    }

    func fetchProductsWithLastPrice() async throws -> [ProductWithLastPrice] {
        do {
            let dtos: [ProductWithLastPriceDTO] = try await client
                .from(Table.productsWithLastPrice)
                .select()
                .eq("active", value: true)
                .order("created_at", ascending: false)
                .execute()
                .value

            return try dtos.map { try $0.toDomain() }
        } catch {
            throw mapAndLogError(error, operation: "fetchProductsWithLastPrice")
        }
    }

    func fetchPriceHistory(productID: UUID) async throws -> [PriceHistoryEntry] {
        do {
            let dtos: [PriceHistoryEntryDTO] = try await client
                .from(Table.priceHistory)
                .select()
                .eq("product_id", value: productID.uuidString.lowercased())
                .order("collected_at", ascending: false)
                .limit(365)
                .execute()
                .value

            let entries = try dtos.map { try $0.toDomain() }
            return entries.sorted { $0.collectedAt < $1.collectedAt }
        } catch {
            throw mapAndLogError(error, operation: "fetchPriceHistory")
        }
    }

    func createProduct(_ input: CreateProductInput) async throws -> Product {
        let validatedURL: URL
        let validatedTargetPrice: Int
        do {
            validatedURL = try ContractValidator.validateURL(input.url, store: input.store)
            validatedTargetPrice = try ContractValidator.validateTargetPrice(input.targetPriceCents)
        } catch let validationError as ContractValidationError {
            throw RepositoryError.validationFailed(validationError)
        }

        do {
            let userID = try await auth.currentUserID()
            let payload = CreateProductRequestDTO(
                userID: userID,
                url: validatedURL.absoluteString,
                store: input.store.rawValue,
                targetPriceCents: validatedTargetPrice,
                title: input.title
            )

            let dto: ProductDTO = try await client
                .from(Table.products)
                .insert(payload)
                .select()
                .single()
                .execute()
                .value

            return try dto.toDomain()
        } catch {
            throw mapAndLogError(error, operation: "createProduct")
        }
    }

    func updateTargetPrice(productID: UUID, targetPriceCents: Int) async throws -> Product {
        let validatedTargetPrice: Int
        do {
            validatedTargetPrice = try ContractValidator.validateTargetPrice(targetPriceCents)
        } catch let validationError as ContractValidationError {
            throw RepositoryError.validationFailed(validationError)
        }

        do {
            let payload = UpdateTargetPriceRequestDTO(targetPriceCents: validatedTargetPrice)
            let dto: ProductDTO = try await client
                .from(Table.products)
                .update(payload)
                .eq("id", value: productID.uuidString.lowercased())
                .select()
                .single()
                .execute()
                .value

            return try dto.toDomain()
        } catch {
            throw mapAndLogError(error, operation: "updateTargetPrice")
        }
    }

    func deleteProduct(productID: UUID) async throws {
        do {
            try await client
                .from(Table.products)
                .delete()
                .eq("id", value: productID.uuidString.lowercased())
                .execute()
        } catch {
            throw mapAndLogError(error, operation: "deleteProduct")
        }
    }

    private func mapAndLogError(_ error: any Error, operation: String) -> RepositoryError {
        let mapped = mapError(error)
        let description = String(describing: mapped)
        logger.error("Supabase operation \(operation, privacy: .public) failed: \(description, privacy: .public)")
        return mapped
    }

    private func mapError(_ error: any Error) -> RepositoryError {
        if let repositoryError = error as? RepositoryError {
            return repositoryError
        }
        if let validationError = error as? ContractValidationError {
            return .validationFailed(validationError)
        }
        if let postgrestError = error as? PostgrestError {
            return mapPostgrestError(postgrestError)
        }
        if let httpError = error as? HTTPError {
            return mapHTTPStatus(httpError.response.statusCode, message: httpError.localizedDescription)
        }
        if error is AuthError {
            return .unauthenticated
        }
        if let urlError = error as? URLError {
            return .networkFailure(urlError.localizedDescription)
        }
        return .unexpected(error.localizedDescription)
    }

    private func mapPostgrestError(_ error: PostgrestError) -> RepositoryError {
        if let code = error.code, code.hasPrefix("PGRST3") {
            return .unauthenticated
        }
        switch error.code {
        case "23505":
            return .duplicateProductURL
        case "42501":
            return .forbidden
        case "PGRST116":
            return .notFound
        default:
            return .unexpected(error.message)
        }
    }

    private func mapHTTPStatus(_ statusCode: Int, message: String) -> RepositoryError {
        switch statusCode {
        case 401:
            return .unauthenticated
        case 403:
            return .forbidden
        case 404:
            return .notFound
        case 409:
            return .duplicateProductURL
        case 429:
            return .rateLimited
        case 500...599:
            return .serverError(statusCode: statusCode)
        default:
            return .unexpected(message)
        }
    }
}
