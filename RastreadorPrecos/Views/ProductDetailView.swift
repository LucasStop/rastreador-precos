import SwiftUI

struct ProductDetailView: View {
    @State private var model: ProductDetailViewModel
    @State private var isEditing = false
    @State private var isConfirmingRemoval = false
    @Environment(\.dismiss) private var dismiss
    private let onChanged: () -> Void

    init(model: ProductDetailViewModel, onChanged: @escaping () -> Void = {}) {
        _model = State(initialValue: model)
        self.onChanged = onChanged
    }

    var body: some View {
        List {
            header
            history
            Section {
                LabeledContent("Preço-alvo", value: Money.format(model.product.targetPriceCents))
                LabeledContent("Menor preço registrado", value: model.lowestPriceCents.map(Money.format) ?? "—")
                Link("Abrir na Kabum", destination: model.product.url)
            }
            Section {
                Button("Remover produto", role: .destructive) { isConfirmingRemoval = true }
            } footer: {
                if let message = model.removalError {
                    Text(message).foregroundStyle(.red)
                }
            }
        }
        .toolbar {
            Button("Editar") { isEditing = true }
        }
        .sheet(isPresented: $isEditing) {
            ProductFormView(
                model: ProductFormViewModel(repository: model.repository, editing: model.product)
            ) { cents in
                model.targetChanged(to: cents)
                onChanged()
            }
        }
        .confirmationDialog("Remover este produto?", isPresented: $isConfirmingRemoval, titleVisibility: .visible) {
            Button("Remover", role: .destructive) {
                Task {
                    if await model.remove() {
                        onChanged()
                        dismiss()
                    }
                }
            }
        } message: {
            Text("O histórico de preços também é apagado.")
        }
        .task { await model.load() }
    }

    private var header: some View {
        Section {
            VStack(alignment: .leading, spacing: 6) {
                Text(model.product.displayName).foregroundStyle(.secondary)
                Text(model.product.lastPriceCents.map(Money.format) ?? "—").font(.largeTitle.bold())
                if model.product.isBelowTarget {
                    BelowTargetBadge()
                }
                if let summary = model.summary {
                    Text(summary).font(.footnote).foregroundStyle(.secondary)
                }
            }
            .listRowBackground(Color.clear)
        }
    }

    private var history: some View {
        Section {
            switch model.state {
            case .loading:
                ProgressView().frame(maxWidth: .infinity)
            case .empty:
                Text("Sem coletas ainda. O gráfico aparece depois da próxima coleta diária.")
                    .foregroundStyle(.secondary)
            case .failed(let message):
                Text(message).foregroundStyle(.red)
                Button("Tentar de novo") { Task { await model.load() } }
            case .loaded:
                Picker("Período", selection: $model.range) {
                    ForEach(HistoryRange.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                if model.visibleHistory.isEmpty {
                    Text("Sem coletas neste período.").foregroundStyle(.secondary)
                } else {
                    PriceChart(entries: model.visibleHistory, targetCents: model.product.targetPriceCents)
                }
            }
        }
    }
}

#if DEBUG
#Preview("Detalhe — com histórico") {
    NavigationStack {
        ProductDetailView(
            model: ProductDetailViewModel(product: PreviewData.belowTarget, repository: PreviewRepository())
        )
    }
    .screenPreview()
}
#Preview("Detalhe — sem coletas") {
    NavigationStack {
        ProductDetailView(
            model: ProductDetailViewModel(product: PreviewData.pending, repository: PreviewRepository(history: []))
        )
    }
    .screenPreview()
}
#Preview("Detalhe — erro no histórico") {
    detail(PreviewData.belowTarget, PreviewRepository(failure: .networkFailure("x")))
        .screenPreview()
}
#Preview("Detalhe — todos os estados") {
    StateGallery {
        detail(PreviewData.belowTarget, PreviewRepository())
        detail(PreviewData.pending, PreviewRepository(history: []))
        detail(PreviewData.belowTarget, PreviewRepository(failure: .networkFailure("x")))
    }
}

@MainActor
private func detail(_ product: ProductWithLastPrice, _ repository: PreviewRepository) -> some View {
    NavigationStack {
        ProductDetailView(model: ProductDetailViewModel(product: product, repository: repository))
    }
}
#endif
