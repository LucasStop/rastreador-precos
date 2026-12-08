import Charts
import SwiftUI

struct PriceChart: View {
    let entries: [PriceHistoryEntry]
    let targetCents: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Chart {
                ForEach(entries) { entry in
                    LineMark(x: .value("Data", entry.collectedAt), y: .value("Preço", reais(entry.priceCents)))
                        .interpolationMethod(.stepEnd)
                }
                if let last = entries.last {
                    PointMark(x: .value("Data", last.collectedAt), y: .value("Preço", reais(last.priceCents)))
                }
                RuleMark(y: .value("Alvo", reais(targetCents)))
                    .foregroundStyle(.green)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
            .chartYScale(domain: .automatic(includesZero: false))
            .frame(height: 180)
            .environment(\.locale, Money.locale)
            Text("— preço diário   - - alvo \(Money.format(targetCents))")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func reais(_ cents: Int) -> Double { Double(cents) / 100 }
}

#if DEBUG
#Preview("Gráfico") {
    PriceChart(entries: PreviewData.history, targetCents: 379_900).padding()
}
#Preview("Gráfico — um ponto") {
    PriceChart(entries: Array(PreviewData.history.suffix(1)), targetCents: 379_900).padding()
}
#endif
