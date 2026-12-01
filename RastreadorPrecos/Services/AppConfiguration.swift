import Foundation

enum ConfigurationError: Error, Equatable {
    case missingSupabaseURL
    case invalidSupabaseURL
    case missingSupabaseAnonKey
}

struct AppConfiguration: Sendable, Equatable {
    let supabaseURL: URL
    let supabaseAnonKey: String

    static func load(
        bundle: Bundle = .main,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        keychain: any KeychainStoring = KeychainStore()
    ) throws -> AppConfiguration {
        let rawURL = try resolveValue(
            key: "SUPABASE_URL",
            bundle: bundle,
            environment: environment,
            keychain: keychain
        )
        guard let rawURL, !rawURL.isEmpty else {
            throw ConfigurationError.missingSupabaseURL
        }
        guard let url = URL(string: rawURL), let scheme = url.scheme, !scheme.isEmpty, url.host != nil else {
            throw ConfigurationError.invalidSupabaseURL
        }

        let rawKey = try resolveValue(
            key: "SUPABASE_ANON_KEY",
            bundle: bundle,
            environment: environment,
            keychain: keychain
        )
        guard let rawKey, !rawKey.isEmpty else {
            throw ConfigurationError.missingSupabaseAnonKey
        }

        return AppConfiguration(supabaseURL: url, supabaseAnonKey: rawKey)
    }

    private static func resolveValue(
        key: String,
        bundle: Bundle,
        environment: [String: String],
        keychain: any KeychainStoring
    ) throws -> String? {
        if let envValue = normalizedValue(environment[key]) {
            return envValue
        }

        if let bundleValue = normalizedValue(bundle.object(forInfoDictionaryKey: key) as? String) {
            return bundleValue
        }

        return normalizedValue(try keychain.read(key: key))
    }

    private static func normalizedValue(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty,
              !trimmed.hasPrefix("$(") else {
            return nil
        }
        return trimmed
    }
}
