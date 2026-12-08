import Foundation
import Observation

@MainActor
@Observable
final class SessionViewModel {
    enum State: Equatable {
        case checking, signedOut, signedIn
    }

    private(set) var state: State = .checking
    private(set) var errorMessage: String?
    private(set) var isWorking = false
    var email = ""
    var password = ""

    private let auth: any AuthServicing

    init(auth: any AuthServicing) {
        self.auth = auth
    }

    var canSubmit: Bool {
        !email.trimmingCharacters(in: .whitespaces).isEmpty && !password.isEmpty && !isWorking
    }

    func restore() async {
        do {
            _ = try await auth.currentUserID()
            state = .signedIn
        } catch RepositoryError.unauthenticated {
            state = .signedOut
        } catch {
            // Sem rede mas com sessão guardada: a lista mostra o erro e permite tentar de novo.
            state = .signedIn
        }
    }

    func signIn() async {
        guard canSubmit else { return }
        isWorking = true
        errorMessage = nil
        defer { isWorking = false }
        do {
            _ = try await auth.signIn(email: email.trimmingCharacters(in: .whitespaces), password: password)
            password = ""
            state = .signedIn
        } catch RepositoryError.unauthenticated {
            errorMessage = "E-mail ou senha incorretos."
        } catch {
            errorMessage = userMessage(for: error)
        }
    }

    func sessionExpired() {
        errorMessage = RepositoryError.unauthenticated.userMessage
        state = .signedOut
    }
}
