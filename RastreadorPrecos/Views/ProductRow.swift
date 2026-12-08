import SwiftUI

struct ProductRow: View {
    let product: ProductWithLastPrice
    var now = Date()

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(product.displayName).font(.headline).lineLimit(2)
                Text(product.statusLine(now: now)).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                Text(product.lastPriceCents.map(Money.format) ?? "—").font(.headline)
                Text("alvo \(Money.format(product.targetPriceCents))").font(.footnote).foregroundStyle(.secondary)
                if product.isBelowTarget {
                    BelowTargetBadge()
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Linha — abaixo do alvo") { List { ProductRow(product: PreviewData.belowTarget) } }
#Preview("Linha — acima do alvo") { List { ProductRow(product: PreviewData.aboveTarget) } }
#Preview("Linha — sem coleta") { List { ProductRow(product: PreviewData.pending) } }
#Preview("Linha — todos os estados") {
    List {
        ProductRow(product: PreviewData.belowTarget)
        ProductRow(product: PreviewData.aboveTarget)
        ProductRow(product: PreviewData.pending)
    }
}
#endif
