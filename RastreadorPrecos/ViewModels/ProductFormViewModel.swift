import Foundation
import Observation

/// Cadastro (US-01) e edição do preço-alvo (US-04) no mesmo formulário.
@MainActor
@Observable
final class ProductFormViewModel {
    var urlText: String
    var priceText: String
    private(set) var urlError: String?
    private(set) var priceError: String?
    private(set) var submitError: String?
    private(set) var isSaving = false

    let editing: ProductWithLastPrice?
    private let repository: any ProductRepository

    init(repository: any ProductRepository, editing: ProductWithLastPrice? = nil) {
        self.repository = repository
        self.editing = editing
        urlText = editing?.url.absoluteString ?? ""
        priceText = editing.map { Money.format($0.targetPriceCents) } ?? ""
    }

    /// Salva e devolve o preço-alvo gravado, ou nil quando há erro (sem requisição se a entrada for inválida).
    func save() async -> Int? {
        urlError = nil
        priceError = nil
        submitError = nil

        let url = editing?.url ?? validatedProductURL()
        if url == nil {
            urlError = "Só links de produto da Kabum por enquanto (kabum.com.br/produto/…)."
        }
        let cents = Money.parseCents(priceText).flatMap { $0 > 0 ? $0 : nil }
        if cents == nil {
            priceError = "Informe um preço maior que zero, como 3.799,00."
        }
        guard let url, let cents else { return nil }

        isSaving = true
        defer { isSaving = false }
        do {
            if let editing {
                _ = try await repository.updateTargetPrice(productID: editing.id, targetPriceCents: cents)
            } else {
                _ = try await repository.createProduct(CreateProductInput(url: url, targetPriceCents: cents))
            }
            return cents
        } catch {
            submitError = userMessage(for: error)
            return nil
        }
    }

    private func validatedProductURL() -> URL? {
        guard let url = try? ContractValidator.validateURL(urlText, store: .kabum),
              url.pathComponents.count > 2, url.pathComponents[1] == "produto" else { return nil }
        return url
    }
}
