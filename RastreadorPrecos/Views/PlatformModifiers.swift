import SwiftUI

#if DEBUG
/// Preview composto: os estados de uma tela lado a lado.
struct StateGallery<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 16) {
                Group { content }.frame(width: 390, height: 720)
            }
        }
    }
}

#Preview("Galeria — exemplo") {
    StateGallery {
        Color.blue
        Color.green
    }
}
#endif

enum PlainInputKind {
    case email, url, price
}

extension View {
    /// Previews de tela no canvas do Mac precisam de tamanho fixo; no iPhone usam o aparelho.
    @ViewBuilder
    func screenPreview() -> some View {
        #if os(macOS)
        frame(width: 420, height: 640)
        #else
        self
        #endif
    }

    /// Teclado certo no iPhone, sem maiúscula automática. No Mac não há o que ajustar.
    @ViewBuilder
    func plainInput(_ kind: PlainInputKind) -> some View {
        #if os(iOS)
        switch kind {
        case .email: keyboardType(.emailAddress).textInputAutocapitalization(.never)
        case .url: keyboardType(.URL).textInputAutocapitalization(.never)
        case .price: keyboardType(.decimalPad)
        }
        #else
        self
        #endif
    }
}
