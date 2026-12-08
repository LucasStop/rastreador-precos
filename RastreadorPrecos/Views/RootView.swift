import SwiftUI

struct RootView: View {
    @State private var session: SessionViewModel
    private let repository: any ProductRepository

    init(dependencies: AppDependencies) {
        _session = State(initialValue: SessionViewModel(auth: dependencies.auth))
        repository = dependencies.repository
    }

    var body: some View {
        switch session.state {
        case .checking:
            ProgressView().task { await session.restore() }
        case .signedOut:
            LoginView(session: session)
        case .signedIn:
            ProductListView(
                model: ProductListViewModel(repository: repository) { session.sessionExpired() }
            )
        }
    }
}

#if DEBUG
#Preview("App — logado") { RootView(dependencies: PreviewData.dependencies()).screenPreview() }
#Preview("App — sem sessão") { RootView(dependencies: PreviewData.dependencies(signedIn: false)).screenPreview() }
#endif
