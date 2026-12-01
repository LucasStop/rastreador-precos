import Foundation
import Supabase

struct SupabaseAuthService: AuthServicing {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func currentUserID() async throws -> UUID {
        do {
            let session = try await client.auth.session
            return session.user.id
        } catch let error as URLError {
            throw RepositoryError.networkFailure(error.localizedDescription)
        } catch {
            throw RepositoryError.unauthenticated
        }
    }

    func signIn(email: String, password: String) async throws -> UUID {
        do {
            let session = try await client.auth.signIn(email: email, password: password)
            return session.user.id
        } catch let error as AuthError {
            throw mapAuthError(error)
        } catch let error as URLError {
            throw RepositoryError.networkFailure(error.localizedDescription)
        } catch {
            throw RepositoryError.unauthenticated
        }
    }

    func signOut() async throws {
        do {
            try await client.auth.signOut()
        } catch let error as URLError {
            throw RepositoryError.networkFailure(error.localizedDescription)
        } catch {
            throw RepositoryError.unexpected(error.localizedDescription)
        }
    }

    private func mapAuthError(_ error: AuthError) -> RepositoryError {
        switch error {
        case .api(_, _, _, let response):
            if response.statusCode == 429 {
                return .rateLimited
            }
            if (500...599).contains(response.statusCode) {
                return .serverError(statusCode: response.statusCode)
            }
            return .unauthenticated
        default:
            return .unauthenticated
        }
    }
}
