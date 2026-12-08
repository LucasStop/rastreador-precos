import SwiftUI

struct ProductListView: View {
    @State private var model: ProductListViewModel
    @State private var isAdding = false

    init(model: ProductListViewModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Produtos")
                .toolbar {
                    Button("Adicionar produto", systemImage: "plus") { isAdding = true }
                }
                .sheet(isPresented: $isAdding) {
                    ProductFormView(model: ProductFormViewModel(repository: model.repository)) { _ in
                        Task { await model.load() }
                    }
                }
                .navigationDestination(for: ProductWithLastPrice.self) { product in
                    ProductDetailView(model: ProductDetailViewModel(product: product, repository: model.repository)) {
                        Task { await model.load() }
                    }
                }
        }
        .task { await model.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .loading:
            ProgressView("Carregando")
        case .empty:
            ContentUnavailableView {
                Label("Nenhum produto", systemImage: "tag")
            } description: {
                Text("Toque em + e cole o link de um produto da Kabum para começar a monitorar o preço.")
            }
        case .failed(let message):
            ContentUnavailableView {
                Label("Não foi possível carregar", systemImage: "wifi.exclamationmark")
            } description: {
                Text(message)
            } actions: {
                Button("Tentar de novo") { Task { await model.retry() } }
            }
        case .loaded(let products):
            List {
                Section {
                    ForEach(products) { product in
                        NavigationLink(value: product) { ProductRow(product: product) }
                    }
                } footer: {
                    Text("Coleta diária. Você recebe uma notificação quando o preço chegar ao alvo.")
                }
            }
            .refreshable { await model.load() }
        }
    }
}

#if DEBUG
#Preview("Lista — com produtos") {
    ProductListView(model: ProductListViewModel(repository: PreviewRepository()))
        .screenPreview()
}
#Preview("Lista — vazia") {
    ProductListView(model: ProductListViewModel(repository: PreviewRepository(products: [])))
        .screenPreview()
}
#Preview("Lista — erro") {
    ProductListView(model: ProductListViewModel(repository: PreviewRepository(failure: .networkFailure("offline"))))
        .screenPreview()
}
#Preview("Lista — carregando") {
    ProductListView(model: ProductListViewModel(repository: PreviewRepository(isSlow: true)))
        .screenPreview()
}
#Preview("Lista — todos os estados") {
    StateGallery {
        ProductListView(model: ProductListViewModel(repository: PreviewRepository(isSlow: true)))
        ProductListView(model: ProductListViewModel(repository: PreviewRepository()))
        ProductListView(model: ProductListViewModel(repository: PreviewRepository(products: [])))
        ProductListView(model: ProductListViewModel(repository: PreviewRepository(failure: .networkFailure("x"))))
    }
}
#endif
