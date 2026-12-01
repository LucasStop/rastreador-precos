# PRD — Rastreador de Preços

App SwiftUI para iPhone e Mac que acompanha preços de produtos e exibe o histórico coletado no Supabase.

## Problem Statement
Acompanhar à mão o preço de produtos como cadeira ergonômica e estação de energia é trabalhoso e dificulta perceber quando o valor cai abaixo do alvo.

## Solution
App SwiftUI (iPhone e Mac) com Swift Charts que cadastra link (apenas Kabum na onda 1) e preço-alvo, permite editar preço-alvo e remover produtos e lê e grava direto no Supabase (sem SwiftData no MVP) o histórico coletado pelo repositório irmão `rastreador-coletor`, com alertas no celular via ntfy.

## User Stories
Cada história tem critério de aceite, que vira teste (ver [TESTING.md](TESTING.md), seção Rastreabilidade).
Se a história envolve tela, ela aparece em [../design/telas.md](../design/telas.md).

| ID | História | Critério de aceite (dado / quando / então) |
|---|---|---|
| US-01 | Cadastrar produto com URL e preço-alvo | Dado uma URL válida da Kabum e um preço-alvo positivo, quando o usuário envia o formulário de cadastro, então o produto é gravado no Supabase e passa a aparecer na lista; dado URL inválida, de loja fora da onda 1 ou preço não positivo, então o app exibe erro acionável sem enviar a requisição. |
| US-02 | Listar produtos monitorados com último preço | Dado produtos cadastrados no Supabase, quando o usuário abre a tela principal, então vê cada produto com último preço (via view `products_with_last_price`), preço-alvo e indicação clara quando o preço está abaixo do alvo; sem produtos exibe estado vazio com atalho para cadastrar; em falha de rede exibe estado de erro com opção de tentar novamente. |
| US-03 | Visualizar gráfico de histórico de preços do produto | Dado um produto com coletas gravadas no Supabase, quando o usuário seleciona o produto na lista, então o app exibe o gráfico temporal em Swift Charts com os pontos de preço e a linha de referência do preço-alvo; sem coletas ainda, exibe estado vazio explicando que aguarda a próxima coleta. |
| US-04 | Editar preço-alvo e remover produto cadastrado | Dado um produto cadastrado, quando o usuário altera o preço-alvo para um valor positivo e confirma, então o novo preço-alvo é gravado no Supabase e atualizado na lista e no detalhe; quando o usuário confirma a remoção do produto, então o registro é excluído no Supabase e sai da lista. |

## Implementation Decisions
- Plataforma e stack: Swift 6, iOS 17+, macOS 14+, SwiftUI, Swift Charts, SDK oficial `supabase-swift` (sem SwiftData no MVP), Supabase Auth numa conta única (Lucas) com RLS por usuário.
- Contrato de dados: `../rastreador-coletor/docs/DATA.md` e `../rastreador-coletor/docs/API.md` (view `products_with_last_price`).
- Lojas na onda 1: apenas Kabum (Mercado Livre adiado: conta sem permissão de app de desenvolvedor). O cadastro valida a URL e aceita só Kabum por enquanto.
- Targets/schemes XcodeGen: `RastreadorPrecos` e `RastreadorPrecosUITests`. Instalação no iPhone via Xcode direto (TestFlight depois).
- Partes do sistema: ver [ARCHITECTURE.md](ARCHITECTURE.md).
- Decisões técnicas e de produto: ver [decisoes.md](decisoes.md).

## Design Decisions
- Design system: [../DESIGN.md](../DESIGN.md). Telas e aprovação: [../design/telas.md](../design/telas.md).
- <PREENCHER: decisões de experiência: plataforma, tema claro/escuro, idiomas>

## Testing Decisions
- Estratégia e matriz por parte: [TESTING.md](TESTING.md).
- Troféu com foco em ViewModels e contrato Supabase (fixtures JSON); sem `swift-snapshot-testing` (prints do simulador revisados manualmente), sem gate de cobertura nem `XCTest measure` no MVP; validação manual obrigatória em iPhone físico antes de fechar tarefa iOS.

## Out of Scope
- Coletor/scraping (fica no repo irmão `rastreador-coletor`), Mercado Livre na onda 1 (adiado: conta sem permissão de app de desenvolvedor), SwiftData / cache offline no MVP, indicador de falha da coleta no app (alerta via ntfy do coletor basta no MVP), distribuição via TestFlight no MVP, comparar lojas do mesmo produto, detectar falsa promoção pelo histórico próprio, Firecrawl.

## Further Notes
- Marco: Semana 1 — rastreador com primeiro alerta real. Pronto quando: alertas reais disparando em pelo menos 5 produtos; 5 produtos reais monitorados por 3 dias seguidos.
