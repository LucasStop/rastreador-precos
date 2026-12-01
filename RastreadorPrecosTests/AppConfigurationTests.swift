import Foundation
@testable import RastreadorPrecos
import Testing

private final class InMemoryKeychainStore: KeychainStoring, @unchecked Sendable {
    private var storage: [String: String]

    init(initial: [String: String] = [:]) {
        self.storage = initial
    }

    func read(key: String) throws -> String? {
        storage[key]
    }

    func save(key: String, value: String) throws {
        storage[key] = value
    }

    func delete(key: String) throws {
        storage.removeValue(forKey: key)
    }
}

struct AppConfigurationTests {
    @Test func loadFromEnvironment() throws {
        let keychain = InMemoryKeychainStore()
        let config = try AppConfiguration.load(
            bundle: Bundle(for: BundleToken.self),
            environment: [
                "SUPABASE_URL": "https://example.supabase.co",
                "SUPABASE_ANON_KEY": "anon-key-value"
            ],
            keychain: keychain
        )

        #expect(config.supabaseURL.absoluteString == "https://example.supabase.co")
        #expect(config.supabaseAnonKey == "anon-key-value")
    }

    @Test func loadFallsBackToKeychain() throws {
        let keychain = InMemoryKeychainStore(initial: [
            "SUPABASE_URL": "https://keychain.supabase.co",
            "SUPABASE_ANON_KEY": "keychain-anon-key"
        ])
        let config = try AppConfiguration.load(
            bundle: Bundle(for: BundleToken.self),
            environment: [:],
            keychain: keychain
        )

        #expect(config.supabaseURL.absoluteString == "https://keychain.supabase.co")
        #expect(config.supabaseAnonKey == "keychain-anon-key")
    }

    @Test func loadThrowsWhenURLIsMissing() {
        let keychain = InMemoryKeychainStore(initial: [
            "SUPABASE_ANON_KEY": "anon-key-value"
        ])

        #expect(throws: ConfigurationError.missingSupabaseURL) {
            _ = try AppConfiguration.load(
                bundle: Bundle(for: BundleToken.self),
                environment: [:],
                keychain: keychain
            )
        }
    }

    @Test func loadThrowsWhenURLIsInvalid() {
        let keychain = InMemoryKeychainStore()

        #expect(throws: ConfigurationError.invalidSupabaseURL) {
            _ = try AppConfiguration.load(
                bundle: Bundle(for: BundleToken.self),
                environment: [
                    "SUPABASE_URL": "not-a-valid-url",
                    "SUPABASE_ANON_KEY": "anon-key-value"
                ],
                keychain: keychain
            )
        }
    }

    @Test func loadThrowsWhenAnonKeyIsMissing() {
        let keychain = InMemoryKeychainStore()

        #expect(throws: ConfigurationError.missingSupabaseAnonKey) {
            _ = try AppConfiguration.load(
                bundle: Bundle(for: BundleToken.self),
                environment: [
                    "SUPABASE_URL": "https://example.supabase.co"
                ],
                keychain: keychain
            )
        }
    }
}

private final class BundleToken {}
