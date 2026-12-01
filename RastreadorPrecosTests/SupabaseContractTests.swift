import Foundation
@testable import RastreadorPrecos
import Testing

struct SupabaseContractTests {
    @Test func fetchProductsWithLastPriceDecodesViewFixtureAndContractQuery() async throws {
        let fixture = try loadFixture("products_with_last_price")
        let env = try StubEnvironment.make(responseData: fixture)
        defer { env.tearDown() }

        let products = try await env.repository.fetchProductsWithLastPrice()

        #expect(products.count == 2)
        #expect(products[0].id == UUID(uuidString: "11111111-1111-1111-1111-111111111111"))
        #expect(products[0].store == .kabum)
        #expect(products[0].targetPriceCents == 199_900)
        #expect(products[0].lastPriceCents == 179_900)
        #expect(products[0].lastPriceCurrency == "BRL")
        #expect(products[0].lastPriceAvailable == true)
        #expect(products[0].lastCollectedAt != nil)

        #expect(products[1].id == UUID(uuidString: "22222222-2222-2222-2222-222222222222"))
        #expect(products[1].title == nil)
        #expect(products[1].lastPriceCents == nil)
        #expect(products[1].lastCollectedAt == nil)

        let request = try #require(env.recorder.all.first)
        #expect(request.method == "GET")
        #expect(request.path == "/rest/v1/products_with_last_price")
        #expect(request.queryItems.contains(URLQueryItem(name: "active", value: "eq.true")))
        #expect(request.queryItems.contains(URLQueryItem(name: "order", value: "created_at.desc.nullslast")))
        #expect(request.headerValue(for: "apikey") == "stub-anon-key")
    }

    @Test func fetchPriceHistoryDecodesFixtureAndOrdersAscending() async throws {
        let fixture = try loadFixture("price_history")
        let env = try StubEnvironment.make(responseData: fixture)
        defer { env.tearDown() }

        let productID = try #require(UUID(uuidString: "11111111-1111-1111-1111-111111111111"))
        let history = try await env.repository.fetchPriceHistory(productID: productID)

        #expect(history.count == 3)
        #expect(history[0].priceCents == 219_900)
        #expect(history[0].currency == "BRL")
        #expect(history[0].available == true)
        #expect(history[1].available == false)
        #expect(history[2].priceCents == 179_900)
        #expect(history[0].collectedAt < history[1].collectedAt)
        #expect(history[1].collectedAt < history[2].collectedAt)

        let request = try #require(env.recorder.all.first)
        #expect(request.method == "GET")
        #expect(request.path == "/rest/v1/price_history")
        #expect(
            request.queryItems.contains(
                URLQueryItem(name: "product_id", value: "eq.11111111-1111-1111-1111-111111111111")
            )
        )
        #expect(request.queryItems.contains(URLQueryItem(name: "order", value: "collected_at.desc.nullslast")))
        #expect(request.queryItems.contains(URLQueryItem(name: "limit", value: "365")))
    }

    @Test func createProductSendsContractPayloadWithUserIDAndDecodesCreatedProduct() async throws {
        let fixture = try loadFixture("product_created")
        let userID = try #require(UUID(uuidString: "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa"))
        let env = try StubEnvironment.make(statusCode: 201, responseData: fixture, userID: userID)
        defer { env.tearDown() }

        let url = try #require(URL(string: "https://www.kabum.com.br/produto/654321/estacao-de-energia"))
        let input = CreateProductInput(
            url: url,
            store: .kabum,
            targetPriceCents: 249_900,
            title: "Estacao de Energia 600W"
        )

        let created = try await env.repository.createProduct(input)

        #expect(created.id == UUID(uuidString: "22222222-2222-2222-2222-222222222222"))
        #expect(created.userID == userID)
        #expect(created.store == .kabum)
        #expect(created.targetPriceCents == 249_900)

        let request = try #require(env.recorder.all.first)
        #expect(request.method == "POST")
        #expect(request.path == "/rest/v1/products")

        let bodyData = try #require(request.body)
        let payload = try #require(JSONSerialization.jsonObject(with: bodyData) as? [String: Any])
        #expect((payload["user_id"] as? String)?.lowercased() == userID.uuidString.lowercased())
        #expect(payload["url"] as? String == url.absoluteString)
        #expect(payload["store"] as? String == "kabum")
        #expect(payload["target_price_cents"] as? Int == 249_900)
        #expect(payload["title"] as? String == "Estacao de Energia 600W")
    }

    @Test func updateTargetPricePatchesProductAndDecodesUpdatedProduct() async throws {
        let fixture = try loadFixture("product_updated")
        let env = try StubEnvironment.make(responseData: fixture)
        defer { env.tearDown() }

        let productID = try #require(UUID(uuidString: "11111111-1111-1111-1111-111111111111"))
        let updated = try await env.repository.updateTargetPrice(productID: productID, targetPriceCents: 165_000)

        #expect(updated.id == productID)
        #expect(updated.targetPriceCents == 165_000)

        let request = try #require(env.recorder.all.first)
        #expect(request.method == "PATCH")
        #expect(request.path == "/rest/v1/products")
        #expect(
            request.queryItems.contains(
                URLQueryItem(name: "id", value: "eq.11111111-1111-1111-1111-111111111111")
            )
        )

        let bodyData = try #require(request.body)
        let payload = try #require(JSONSerialization.jsonObject(with: bodyData) as? [String: Any])
        #expect(payload["target_price_cents"] as? Int == 165_000)
    }

    @Test func deleteProductSendsDeleteByID() async throws {
        let env = try StubEnvironment.make(statusCode: 204, responseData: Data())
        defer { env.tearDown() }

        let productID = try #require(UUID(uuidString: "11111111-1111-1111-1111-111111111111"))
        try await env.repository.deleteProduct(productID: productID)

        let request = try #require(env.recorder.all.first)
        #expect(request.method == "DELETE")
        #expect(request.path == "/rest/v1/products")
        #expect(
            request.queryItems.contains(
                URLQueryItem(name: "id", value: "eq.11111111-1111-1111-1111-111111111111")
            )
        )
    }

    @Test func createProductRejectsNonPositiveTargetPriceWithoutNetworkCall() async throws {
        let env = try StubEnvironment.make(responseData: Data())
        defer { env.tearDown() }

        let url = try #require(URL(string: "https://www.kabum.com.br/produto/123"))
        let input = CreateProductInput(url: url, store: .kabum, targetPriceCents: 0)

        await #expect(throws: RepositoryError.validationFailed(.nonPositiveTargetPrice(0))) {
            _ = try await env.repository.createProduct(input)
        }
        #expect(env.recorder.all.isEmpty)
    }

    @Test func createProductRejectsUnsupportedURLSchemeWithoutNetworkCall() async throws {
        let env = try StubEnvironment.make(responseData: Data())
        defer { env.tearDown() }

        let httpURL = try #require(URL(string: "http://www.kabum.com.br/produto/123"))
        let httpInput = CreateProductInput(url: httpURL, store: .kabum, targetPriceCents: 100_000)

        await #expect(throws: RepositoryError.validationFailed(.invalidURL(httpURL.absoluteString))) {
            _ = try await env.repository.createProduct(httpInput)
        }

        let foreignURL = try #require(URL(string: "https://evil.example.com/produto/123"))
        let foreignInput = CreateProductInput(url: foreignURL, store: .kabum, targetPriceCents: 100_000)

        await #expect(throws: RepositoryError.validationFailed(.invalidURL(foreignURL.absoluteString))) {
            _ = try await env.repository.createProduct(foreignInput)
        }
        #expect(env.recorder.all.isEmpty)
    }

    @Test func fetchProductsMapsExpiredJWTPostgrestErrorToUnauthenticated() async throws {
        let expiredPayload = Data(
            #"{"code":"PGRST303","details":null,"hint":null,"message":"JWT expired"}"#.utf8
        )
        let env = try StubEnvironment.make(statusCode: 401, responseData: expiredPayload)
        defer { env.tearDown() }

        await #expect(throws: RepositoryError.unauthenticated) {
            _ = try await env.repository.fetchProductsWithLastPrice()
        }
    }

    @Test func contractValidatorRejectsNonAlphabeticCurrencyAndPartialLastPrice() throws {
        #expect(throws: ContractValidationError.invalidCurrency("1$X")) {
            _ = try ContractValidator.validateCurrency("1$X")
        }

        let partialJSON = Data(
            #"""
            {
              "id": "11111111-1111-1111-1111-111111111111",
              "user_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa",
              "url": "https://www.kabum.com.br/produto/123",
              "store": "kabum",
              "target_price_cents": 100000,
              "title": "Item",
              "active": true,
              "last_alerted_at": null,
              "last_alerted_price_cents": null,
              "created_at": "2026-12-01T09:00:00Z",
              "updated_at": "2026-12-01T09:00:00Z",
              "last_price_cents": 90000,
              "last_price_currency": null,
              "last_price_available": true,
              "last_collected_at": "2026-12-01T09:00:00Z"
            }
            """#.utf8
        )
        let dto = try JSONDecoder().decode(ProductWithLastPriceDTO.self, from: partialJSON)
        #expect(throws: ContractValidationError.inconsistentLastPriceSnapshot) {
            _ = try dto.toDomain()
        }
    }
}

struct SupabaseValidationAndAuthTests {
    @Test func updateTargetPriceRejectsNegativeValueWithoutNetworkCall() async throws {
        let env = try StubEnvironment.make(responseData: Data())
        defer { env.tearDown() }

        let productID = UUID()
        await #expect(throws: RepositoryError.validationFailed(.nonPositiveTargetPrice(-50))) {
            _ = try await env.repository.updateTargetPrice(productID: productID, targetPriceCents: -50)
        }
        #expect(env.recorder.all.isEmpty)
    }

    @Test func fetchProductsRejectsUnsupportedStoreFromDTO() async throws {
        let fixture = try loadFixture("product_invalid_store")
        let env = try StubEnvironment.make(responseData: fixture)
        defer { env.tearDown() }

        await #expect(throws: RepositoryError.validationFailed(.unsupportedStore("mercadolivre"))) {
            _ = try await env.repository.fetchProductsWithLastPrice()
        }
    }

    @Test func createProductRejectsInvalidTargetPriceReturnedByServer() async throws {
        let fixture = try loadFixture("product_invalid_target_price")
        let env = try StubEnvironment.make(statusCode: 201, responseData: fixture)
        defer { env.tearDown() }

        let url = try #require(URL(string: "https://www.kabum.com.br/produto/123456/cadeira-ergonomica"))
        let input = CreateProductInput(url: url, store: .kabum, targetPriceCents: 150_000)

        await #expect(throws: RepositoryError.validationFailed(.nonPositiveTargetPrice(0))) {
            _ = try await env.repository.createProduct(input)
        }
    }

    @Test func fetchPriceHistoryRejectsNegativePriceFromDTO() async throws {
        let fixture = try loadFixture("price_history_negative_price")
        let env = try StubEnvironment.make(responseData: fixture)
        defer { env.tearDown() }

        let productID = try #require(UUID(uuidString: "11111111-1111-1111-1111-111111111111"))
        await #expect(throws: RepositoryError.validationFailed(.negativePrice(-100))) {
            _ = try await env.repository.fetchPriceHistory(productID: productID)
        }
    }

    @Test func createProductMapsDuplicateURLErrorFromPostgrest() async throws {
        let fixture = try loadFixture("postgrest_duplicate_url_error")
        let env = try StubEnvironment.make(statusCode: 409, responseData: fixture)
        defer { env.tearDown() }

        let url = try #require(URL(string: "https://www.kabum.com.br/produto/654321/estacao-de-energia"))
        let input = CreateProductInput(url: url, store: .kabum, targetPriceCents: 249_900)

        await #expect(throws: RepositoryError.duplicateProductURL) {
            _ = try await env.repository.createProduct(input)
        }
    }

    @Test func createProductThrowsUnauthenticatedWhenAuthHasNoSession() async throws {
        let env = try StubEnvironment.make(responseData: Data(), userID: nil)
        defer { env.tearDown() }

        let url = try #require(URL(string: "https://www.kabum.com.br/produto/123"))
        let input = CreateProductInput(url: url, store: .kabum, targetPriceCents: 100_000)

        await #expect(throws: RepositoryError.unauthenticated) {
            _ = try await env.repository.createProduct(input)
        }
        #expect(env.recorder.all.isEmpty)
    }

    @Test func authServiceSignInReturnsUserIDFromStubbedSession() async throws {
        let fixture = try loadFixture("auth_session")
        let env = try StubEnvironment.make(responseData: fixture)
        defer { env.tearDown() }

        let expectedUserID = try #require(UUID(uuidString: "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa"))
        let signedInID = try await env.authService.signIn(email: "lucas@example.com", password: "stub-password")

        #expect(signedInID == expectedUserID)

        let currentID = try await env.authService.currentUserID()
        #expect(currentID == expectedUserID)

        let request = try #require(env.recorder.all.first)
        #expect(request.method == "POST")
        #expect(request.path == "/auth/v1/token")
    }

    @Test func authServiceCurrentUserIDThrowsUnauthenticatedWithoutSession() async throws {
        let env = try StubEnvironment.make(responseData: Data())
        defer { env.tearDown() }

        await #expect(throws: RepositoryError.unauthenticated) {
            _ = try await env.authService.currentUserID()
        }
    }
}
