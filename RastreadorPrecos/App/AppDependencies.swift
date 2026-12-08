import Foundation

struct AppDependencies {
    let auth: any AuthServicing
    let repository: any ProductRepository

    static func make(arguments: [String] = ProcessInfo.processInfo.arguments) -> AppDependencies? {
        #if DEBUG
        // Testes de UI rodam com dados falsos, nunca com o Supabase real.
        if arguments.contains("-uiTestFakes") {
            return PreviewData.dependencies(signedIn: !arguments.contains("-uiTestSignedOut"))
        }
        #endif
        guard let configuration = try? AppConfiguration.load() else { return nil }
        let client = SupabaseClientFactory.makeClient(configuration: configuration)
        let auth = SupabaseAuthService(client: client)
        return AppDependencies(auth: auth, repository: SupabaseProductRepository(client: client, auth: auth))
    }
}
