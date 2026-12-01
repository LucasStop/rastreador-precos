# Estratégia de testes — Rastreador de Preços

Decisão de quais testes valem para cada parte do projeto. Catálogo de tipos e matriz default: `~/.claude/TESTES.md`. Partes definidas em [ARCHITECTURE.md](ARCHITECTURE.md). Estratégia aprovada pelo Lucas antes da implementação.

Status: rascunho (aprovada em AAAA-MM-DD)

## 1. Formato da suíte
- Formato: Troféu
- Por quê: O risco mora na interação entre ViewModels, contrato do Supabase e telas SwiftUI (iPhone e Mac), não em funções isoladas: análise estática na base, testes unitários/integração das ViewModels e do cliente com fixtures como foco, poucas jornadas E2E/UI e validação manual obrigatória em iPhone físico antes de fechar tarefa iOS.

## 2. Testes por parte

Preencher uma linha por parte listada em ARCHITECTURE.md. Tipos: estático, unitário, componente, integração, API, contrato, E2E, aceitação, visual, desempenho, segurança, acessibilidade, migração.

| Parte | Risco principal | Tipos aplicados | Ferramenta | Roda em | Fora de escopo e motivo |
|---|---|---|---|---|---|
| Interface (telas e componentes SwiftUI + Swift Charts) | Jornada quebrada, divergência do protótipo aprovado em `design/telas.md`, layout quebrado entre iOS e macOS | estático, componente, E2E/UI, visual, acessibilidade, manual em aparelho | SwiftLint, SwiftUI Previews, XCUITest (`performAccessibilityAudit`), revisão de prints do simulador (`<PREENCHER: swift-snapshot-testing se adotado>`), iPhone físico | local, PR (smoke/UI), antes de fechar tarefa iOS (aparelho físico) | E2E só nas jornadas críticas do MVP; casos de borda ficam nas ViewModels |
| Domínio / regras de negócio (ViewModels, validação de URL e preço-alvo, formatação) | Cadastro com URL ou preço inválido, cálculo errado de alvo atingido, estado de tela inconsistente | unitário, integração | Swift Testing / XCTest com cliente fake | local, PR | Testes acoplados a SwiftUI ou rede real |
| Persistência e integrações externas (cliente Supabase, DTOs, cache local se houver) | Contrato divergente de `../rastreador-coletor/docs/API.md` e `DATA.md`, erro HTTP/rede mal tratado, decodificação quebrada | contrato, integração (API simulada) | Swift Testing / XCTest com stub de rede (`URLProtocol` ou protocolo fake) e fixtures JSON do contrato | local, PR | Supabase real nunca roda no CI/PR |
| Autenticação e permissões (chaves/Keychain) | Vazamento de segredo no repo ou logs, falha ao ler credenciais | estático, segurança, unitário | gitleaks, Swift Testing / XCTest com fake de Keychain | local (pré-commit), PR | Pentest formal (app de uso pessoal) |
| Infra, build e observabilidade | Quebra do `project.yml`, warnings ignorados, regressão de acessibilidade ou travamento de UI | estático, acessibilidade, desempenho, manual em aparelho | `xcodegen generate`, `swiftlint --strict`, `xcodebuild`, Accessibility Inspector, XCTest `measure` + Instruments, iPhone físico | local, PR, sob demanda antes de release | Sem SLA contínuo (uso pessoal) |

"Roda em": local (pré-commit ou sob demanda), PR (CI bloqueante), deploy (smoke pós-deploy), nightly (agendado).

## 3. Testes do projeto inteiro
- Estático: `swiftlint --strict` + compilador Swift com warnings relevantes + `gitleaks`, no `lefthook.yml` e no CI.
- Smoke: No primeiro job do CI: `xcodegen generate`, build limpo e suíte unitária verde. Após instalar no iPhone físico: smoke manual dos 3 fluxos do MVP (cadastrar produto, ver lista com último preço, abrir gráfico de histórico).
- Regressão: a suíte completa roda em todo PR. Bug corrigido entra com teste que falha antes da correção, no mesmo PR.
- Aceitação: cada história do `PRD.md` tem ao menos um teste automatizado e uma checagem manual em aparelho físico iOS ligados ao critério de aceite. Mapa em [Rastreabilidade](#5-rastreabilidade).
- Exploratório: antes de fechar cada marco (ex.: Semana 1 com 5 produtos reais), charter de 30 min no iPhone físico e no Mac cobrindo cadastro, atualização da lista, gráfico, modo claro/escuro e comportamento sem internet.
- Não funcionais: desempenho (`XCTest measure` + Instruments; meta `<PREENCHER: ex.: lista e gráfico renderizam sem queda de frames>`), segurança (`gitleaks` + revisão de entitlements e Keychain), acessibilidade (`XCUITest performAccessibilityAudit` + Accessibility Inspector + Dynamic Type), compatibilidade (iOS 17+ em iPhone físico e macOS 14+).

## 4. Regras
- Cada teste no nível mais baixo que pega o defeito; sem repetir caso de borda entre níveis.
- Teste de regra de negócio nasce antes ou junto do código (TDD, `/tdd`).
- Dependência externa nunca é real nos testes automatizados de PR: usar fake, stub ou servidor de teste. Produção nunca.
- Dados de teste: fixtures JSON estáticas alinhadas a `../rastreador-coletor/docs/API.md` e `DATA.md`, sem dado pessoal real.
- Flaky: corrigir ou quarentenar com issue em até 1 semana; nunca reexecutar até passar.
- Cobertura: gate de `<PREENCHER: %>` sobre domínio, ViewModels e parsing de contrato. Cobertura é alarme, não meta.
- Teste visual/E2E de tela referencia o protótipo aprovado em `design/telas.md`.
- Dispositivo físico iOS: nenhuma tarefa que altere o app iOS é fechada sem teste manual em iPhone físico (decisão registrada em `docs/decisoes.md`).

## 5. Rastreabilidade

| História (PRD) | Critério de aceite | Teste(s) | Nível |
|---|---|---|---|
| US-01 | Dado um link válido e um preço-alvo positivo, quando o usuário cadastra o produto, então o registro é enviado ao Supabase e passa a aparecer na lista | `<PREENCHER: App>Tests/AddProductViewModelTests.swift`, `<PREENCHER: App>UITests/AddProductFlowTests.swift`, checagem manual em iPhone físico | unitário, integração, E2E/UI, manual em aparelho |
| US-02 | Dado produtos cadastrados no Supabase, quando o usuário abre a lista, então vê cada produto com último preço, preço-alvo e estado de alvo atingido (além dos estados vazio, carregando e erro) | `<PREENCHER: App>Tests/ProductListViewModelTests.swift`, `<PREENCHER: App>Tests/SupabaseContractTests.swift`, `<PREENCHER: App>UITests/ProductListFlowTests.swift`, checagem manual em iPhone físico | unitário, contrato, E2E/UI, manual em aparelho |
| US-03 | Dado um produto com histórico de preços no Supabase, quando o usuário abre o detalhe, então vê o gráfico de histórico em Swift Charts com referência do preço-alvo | `<PREENCHER: App>Tests/PriceHistoryViewModelTests.swift`, `<PREENCHER: App>UITests/PriceHistoryFlowTests.swift`, checagem manual em iPhone físico | unitário, integração, E2E/UI, manual em aparelho |

## 6. Comandos

```bash
xcodegen generate                                                                                  # gera .xcodeproj a partir de project.yml
swiftlint --strict                                                                                 # estático
xcodebuild test -scheme <PREENCHER: scheme> -destination 'platform=macOS'                          # unitário + integração + contrato (macOS)
xcodebuild test -scheme <PREENCHER: scheme> -destination 'platform=iOS Simulator,name=iPhone 16'   # unitário + integração + contrato (iOS)
xcodebuild test -scheme <PREENCHER: scheme de UI tests> -destination 'platform=macOS'              # E2E/UI
```

## 7. Pronto (Definition of Done) para PR
- [ ] Testes novos ou alterados cobrem a mudança no nível certo
- [ ] Suíte completa verde no CI
- [ ] Bug corrigido tem teste de regressão
- [ ] Tela nova ou alterada tem protótipo aprovado e teste (E2E/visual/a11y) conforme a tabela da seção 2
- [ ] Alteração iOS validada manualmente em dispositivo físico antes de fechar a tarefa
- [ ] Este arquivo atualizado se a estratégia mudou

## Questões em aberto
- Qual o nome exato dos schemes (`<PREENCHER: scheme>` e `<PREENCHER: scheme de UI tests>`) no `project.yml`?
- Qual percentual de cobertura usar como alarme para domínio/ViewModels (ex.: 80%)?
- Adotar `swift-snapshot-testing` já no MVP ou manter a verificação visual por prints do simulador revisados (como no brief)?
- Definir meta numérica de desempenho para o teste com `XCTest measure` (ou manter apenas alerta manual no MVP).
- Sincronizar as histórias US-01 a US-03 na tabela de User Stories de `docs/PRD.md`, que ainda está com o marcador de exemplo.
