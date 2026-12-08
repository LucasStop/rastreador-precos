import Foundation

/// Dinheiro em centavos, sempre em reais e no padrão pt-BR.
enum Money {
    static let locale = Locale(identifier: "pt_BR")

    static func format(_ cents: Int) -> String {
        (Decimal(cents) / 100).formatted(.currency(code: "BRL").locale(locale))
    }

    /// Aceita "3799", "3.799,00", "R$ 3.799,90" e "99.5". Devolve nil para texto inválido ou negativo.
    static func parseCents(_ text: String) -> Int? {
        var value = text.replacingOccurrences(of: "R$", with: "").filter { !$0.isWhitespace }
        guard !value.isEmpty, value.allSatisfy({ "0123456789.,".contains($0) }) else { return nil }
        if value.contains(",") {
            value = value.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
        } else if let lastDot = value.lastIndex(of: "."), value.distance(from: lastDot, to: value.endIndex) == 4 {
            value = value.replacingOccurrences(of: ".", with: "")
        }
        guard value.filter({ $0 == "." }).count <= 1,
              let number = Decimal(string: value, locale: Locale(identifier: "en_US_POSIX")),
              number < 100_000_000 else { return nil }
        return NSDecimalNumber(decimal: number * 100).intValue
    }
}

extension ProductWithLastPrice {
    var displayName: String {
        if let title, !title.isEmpty { return title }
        return url.lastPathComponent.replacingOccurrences(of: "-", with: " ")
    }

    /// Mesma regra do alerta do coletor: disponível e preço menor ou igual ao alvo.
    var isBelowTarget: Bool {
        guard let lastPriceCents, lastPriceAvailable == true else { return false }
        return lastPriceCents <= targetPriceCents
    }

    func statusLine(now: Date) -> String {
        guard let lastCollectedAt else { return "Kabum · aguardando a primeira coleta" }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Money.locale
        formatter.unitsStyle = .short
        let when = formatter.localizedString(for: lastCollectedAt, relativeTo: now)
        let availability = lastPriceAvailable == false ? " · indisponível" : ""
        return "Kabum · atualizado \(when)\(availability)"
    }

    func replacingTarget(_ cents: Int) -> ProductWithLastPrice {
        ProductWithLastPrice(
            id: id, userID: userID, url: url, store: store, targetPriceCents: cents, title: title, active: active,
            lastAlertedAt: lastAlertedAt, lastAlertedPriceCents: lastAlertedPriceCents, createdAt: createdAt,
            updatedAt: updatedAt, lastPriceCents: lastPriceCents, lastPriceCurrency: lastPriceCurrency,
            lastPriceAvailable: lastPriceAvailable, lastCollectedAt: lastCollectedAt
        )
    }
}

extension RepositoryError {
    var userMessage: String {
        switch self {
        case .unauthenticated: "Sua sessão expirou. Entre de novo."
        case .forbidden: "Sua conta não tem acesso a este produto."
        case .notFound: "Este produto não existe mais."
        case .duplicateProductURL: "Este produto já está sendo monitorado."
        case .validationFailed: "Dados inválidos recebidos ou informados."
        case .rateLimited: "Muitas tentativas. Aguarde um pouco."
        case .serverError: "O servidor falhou. Tente de novo."
        case .networkFailure: "Sem conexão. Verifique a internet e tente de novo."
        case .unexpected: "Algo deu errado. Tente de novo."
        }
    }
}

func userMessage(for error: any Error) -> String {
    ((error as? RepositoryError) ?? .unexpected(error.localizedDescription)).userMessage
}
