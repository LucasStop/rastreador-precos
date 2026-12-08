import SwiftUI

struct LoginView: View {
    @Bindable var session: SessionViewModel

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Rastreador").font(.largeTitle.bold())
                    Text("Entre com a sua conta para ver os produtos monitorados.")
                        .foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
            }
            Section {
                TextField("E-mail", text: $session.email)
                    .textContentType(.username)
                    .autocorrectionDisabled()
                    .plainInput(.email)
                SecureField("Senha", text: $session.password)
                    .textContentType(.password)
                    .onSubmit { Task { await session.signIn() } }
            } footer: {
                if let message = session.errorMessage {
                    Text(message).foregroundStyle(.red)
                }
            }
            Section {
                Button {
                    Task { await session.signIn() }
                } label: {
                    Text(session.isWorking ? "Entrando…" : "Entrar").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!session.canSubmit)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } footer: {
                Text("Conta única criada no Supabase. Sem cadastro pelo app.")
            }
        }
        .formStyle(.grouped)
    }
}

#if DEBUG
#Preview("Entrar") {
    LoginView(session: SessionViewModel(auth: PreviewAuth(signedIn: false)))
        .screenPreview()
}
#Preview("Entrar — sessão expirada") {
    let session = SessionViewModel(auth: PreviewAuth(signedIn: false))
    session.sessionExpired()
    return LoginView(session: session)
        .screenPreview()
}
#Preview("Entrar — credencial errada") {
    let session = SessionViewModel(auth: PreviewAuth(signedIn: false, rejectsSignIn: true))
    session.email = "teste@example.com"
    session.password = "x"
    return LoginView(session: session)
        .task { await session.signIn() }
        .screenPreview()
}
#Preview("Entrar — todos os estados") {
    let expired = SessionViewModel(auth: PreviewAuth(signedIn: false))
    expired.sessionExpired()
    return StateGallery {
        LoginView(session: SessionViewModel(auth: PreviewAuth(signedIn: false)))
        LoginView(session: expired)
    }
}
#endif
