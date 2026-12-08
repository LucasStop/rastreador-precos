import SwiftUI

@main
struct RastreadorPrecosApp: App {
    private let dependencies = AppDependencies.make()

    var body: some Scene {
        WindowGroup {
            if let dependencies {
                RootView(dependencies: dependencies)
            } else {
                ContentUnavailableView(
                    "App sem configuração",
                    systemImage: "wrench.and.screwdriver",
                    description: Text("Preencha Config/Secrets.xcconfig e gere o app de novo.")
                )
            }
        }
    }
}
