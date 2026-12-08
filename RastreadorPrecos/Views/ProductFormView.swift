import SwiftUI

struct ProductFormView: View {
    @State private var model: ProductFormViewModel
    @Environment(\.dismiss) private var dismiss
    private let onSaved: (Int) -> Void

    init(model: ProductFormViewModel, onSaved: @escaping (Int) -> Void = { _ in }) {
        _model = State(initialValue: model)
        self.onSaved = onSaved
    }

    private var isEditing: Bool { model.editing != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(
                        "Link do produto",
                        text: $model.urlText,
                        prompt: Text(verbatim: "kabum.com.br/produto/…"),
                        axis: .vertical
                    )
                    .labelsHidden()
                        .autocorrectionDisabled()
                        .plainInput(.url)
                        .disabled(isEditing)
                        .accessibilityIdentifier("urlField")
                } header: {
                    Text("Link do produto")
                } footer: {
                    footer(model.urlError, help: "Cole o link da página do produto na Kabum.")
                }
                Section {
                    TextField("R$ 0,00", text: $model.priceText)
                        .plainInput(.price)
                        .accessibilityIdentifier("priceField")
                } header: {
                    Text("Preço-alvo")
                } footer: {
                    footer(model.priceError, help: "Você recebe uma notificação quando o preço chegar a este valor.")
                }
                if let message = model.submitError {
                    Section { Text(message).foregroundStyle(.red) }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "Editar produto" : "Novo produto")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Salvar" : "Adicionar") {
                        Task {
                            if let cents = await model.save() {
                                onSaved(cents)
                                dismiss()
                            }
                        }
                    }
                    .disabled(model.isSaving)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 300)
        #endif
    }

    private func footer(_ error: String?, help: String) -> some View {
        Text(error ?? help).foregroundStyle(error == nil ? Color.secondary : Color.red)
    }
}

#if DEBUG
#Preview("Novo produto") {
    ProductFormView(model: ProductFormViewModel(repository: PreviewRepository()))
        .screenPreview()
}
#Preview("Editar preço-alvo") {
    ProductFormView(model: ProductFormViewModel(repository: PreviewRepository(), editing: PreviewData.belowTarget))
        .screenPreview()
}
#Preview("Novo produto — erro de URL") {
    InvalidLinkForm().screenPreview()
}
#Preview("Formulário — todos os estados") {
    StateGallery {
        ProductFormView(model: ProductFormViewModel(repository: PreviewRepository()))
        InvalidLinkForm()
        ProductFormView(model: ProductFormViewModel(repository: PreviewRepository(), editing: PreviewData.belowTarget))
    }
}

private struct InvalidLinkForm: View {
    @State private var model = ProductFormViewModel(repository: PreviewRepository())

    var body: some View {
        ProductFormView(model: model).task {
            model.urlText = "https://www.pichau.com.br/placa-de-video"
            model.priceText = "3.799,00"
            _ = await model.save()
        }
    }
}
#endif
