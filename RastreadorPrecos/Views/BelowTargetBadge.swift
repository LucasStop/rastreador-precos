import SwiftUI

/// Selo com seta e texto: o estado nunca depende só da cor.
struct BelowTargetBadge: View {
    @Environment(\.colorScheme) private var colorScheme

    /// O verde do sistema sobre fundo claro não tem contraste suficiente para texto pequeno.
    private var textColor: Color {
        colorScheme == .dark ? .green : Color(red: 0.05, green: 0.40, blue: 0.16)
    }

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "arrow.down").accessibilityHidden(true)
            Text("abaixo do alvo")
        }
            .font(.caption.weight(.semibold))
            .foregroundStyle(textColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(.green.opacity(0.15), in: Capsule())
    }
}

#if DEBUG
#Preview("Selo — claro") { BelowTargetBadge().padding().preferredColorScheme(.light) }
#Preview("Selo — escuro") { BelowTargetBadge().padding().preferredColorScheme(.dark) }
#endif
