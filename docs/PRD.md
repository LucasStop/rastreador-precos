# PRD — Rastreador de Preços

App SwiftUI para iPhone e Mac que acompanha preços de produtos e exibe o histórico coletado no Supabase.

## Problem Statement
Acompanhar à mão o preço de produtos como cadeira ergonômica e estação de energia é trabalhoso e dificulta perceber quando o valor cai abaixo do alvo.

## Solution
App SwiftUI (iPhone e Mac) com SwiftData e Swift Charts que cadastra link e preço-alvo e lê do Supabase o histórico coletado pelo repositório irmão `rastreador-coletor`, com alertas no celular via ntfy.

## User Stories
Cada história tem critério de aceite, que vira teste (ver [TESTING.md](TESTING.md), seção Rastreabilidade).
Se a história envolve tela, ela aparece em [../design/telas.md](../design/telas.md).

| ID | História | Critério de aceite (dado / quando / então) |
|---|---|---|
| US-01 | Como <papel>, quero <ação>, para <benefício> | Dado <contexto>, quando <ação>, então <resultado> |

## Implementation Decisions
- Plataforma e stack: iOS 17+, macOS 14+, SwiftUI, SwiftData, Swift Charts, Supabase
- Partes do sistema: ver [ARCHITECTURE.md](ARCHITECTURE.md).
- Decisões técnicas e de produto: ver [decisoes.md](decisoes.md).

## Design Decisions
- Design system: [../DESIGN.md](../DESIGN.md). Telas e aprovação: [../design/telas.md](../design/telas.md).
- <PREENCHER: decisões de experiência: plataforma, tema claro/escuro, idiomas>

## Testing Decisions
- Estratégia e matriz por parte: [TESTING.md](TESTING.md).
- <PREENCHER: o que torna um bom teste aqui, módulos que merecem teste mais pesado>

## Out of Scope
- Coletor/scraping (fica no repo irmão `rastreador-coletor`), comparar lojas do mesmo produto, detectar falsa promoção pelo histórico próprio, Firecrawl.

## Further Notes
- Marco: Semana 1 — rastreador com primeiro alerta real. Pronto quando: alertas reais disparando em pelo menos 5 produtos; 5 produtos reais monitorados por 3 dias seguidos.
