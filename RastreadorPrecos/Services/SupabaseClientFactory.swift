import Foundation
import Supabase

enum SupabaseClientFactory {
    static func makeClient(
        configuration: AppConfiguration,
        session: URLSession = .shared,
        authStorage: any AuthLocalStorage = AuthClient.Configuration.defaultLocalStorage,
        autoRefreshToken: Bool = true
    ) -> SupabaseClient {
        let options = SupabaseClientOptions(
            auth: SupabaseClientOptions.AuthOptions(
                storage: authStorage,
                autoRefreshToken: autoRefreshToken,
                emitLocalSessionAsInitialSession: true
            ),
            global: SupabaseClientOptions.GlobalOptions(
                session: session
            )
        )

        return SupabaseClient(
            supabaseURL: configuration.supabaseURL,
            supabaseKey: configuration.supabaseAnonKey,
            options: options
        )
    }
}
