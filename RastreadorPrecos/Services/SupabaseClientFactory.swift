import Foundation
import Supabase

enum SupabaseClientFactory {
    static func makeClient(configuration: AppConfiguration) -> SupabaseClient {
        SupabaseClient(
            supabaseURL: configuration.supabaseURL,
            supabaseKey: configuration.supabaseAnonKey
        )
    }
}
