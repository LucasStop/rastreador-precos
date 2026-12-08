# Estratégia de testes — Rastreador de Preços

Decisão de quais testes valem para cada parte do projeto. Catálogo de tipos e matriz default: `~/.claude/TESTES.md`. Partes definidas em [ARCHITECTURE.md](ARCHITECTURE.md). Estratégia aprovada pelo Lucas antes da implementação.

Status: aprovada em 2026-12-01

## 1. Formato da suíte
- Formato: Troféu
- Por quê: O risco mora na interação entre ViewModels, contrato do Supabase e telas SwiftUI (iPhone e Mac), não em funções isoladas: análise estática na base, testes unitários/integração das ViewModels e do cliente com fixtures como foco, poucas jornadas E2E/UI e validação manual obrigatória em iPhone físico antes de fechar tarefa iOS.

## 2. Testes por parte

Preencher uma linha por parte listada em ARCHITECTURE.md. Tipos: estático, unitário, componente, integração, API, contrato, E2E, aceitação, visual, desempenho, segurança, acessibilidade, migração.

| Parte | Risco principal | Tipos aplicados | Ferramenta | Roda em | Fora de escopo e motivo |
|---|---|---|---|---|---|
| Interface (telas e componentes SwiftUI + Swift Charts) | Jornada quebrada, divergência do protótipo aprovado em `design/telas.md`, layout quebrado entre iOS e macOS | estático, componente, E2E/UI, visual, acessibilidade, manual em aparelho | SwiftLint, SwiftUI Previews, XCUITest (`performAccessibilityAudit`), prints do simulador revisados manualmente, iPhone físico | local, PR (smoke/UI), antes de fechar tarefa iOS (aparelho físico) | Sem `swift-snapshot-testing` no MVP; E2E só nas jornadas críticas e casos de borda nas ViewModels |
| Domínio / regras de negócio (ViewModels, validação de URL Kabum e preço-alvo, formatação) | Cadastro com URL fora da Kabum ou preço inválido, cálculo errado de alvo atingido, estado de tela inconsistente | unitário, integração | Swift Testing / XCTest com cliente fake | local, PR | Testes acoplados a SwiftUI ou rede real |
| Persistência e integrações externas (cliente `supabase-swift`, DTOs, view `products_with_last_price`, sem SwiftData no MVP) | Contrato divergente de `../rastreador-coletor/docs/API.md` e `DATA.md`, erro HTTP/rede mal tratado, decodificação quebrada | contrato, integração (API simulada) | Swift Testing / XCTest com protocolo fake e fixtures JSON do contrato | local, PR | Supabase real nunca roda no CI/PR |
| Autenticação e permissões (Supabase Auth, sessão/Keychain) | Vazamento de segredo no repo ou logs, falha ao ler credenciais ou sessão | estático, segurança, unitário | gitleaks, Swift Testing / XCTest com fake de Keychain | local (pré-commit), PR | Pentest formal (app de uso pessoal) |
| Infra, build e observabilidade | Quebra do `project.yml`, warnings ignorados, regressão de acessibilidade ou travamento de UI | estático, acessibilidade, manual em aparelho | `xcodegen generate`, `swiftlint --strict`, `xcodebuild`, Accessibility Inspector, Instruments sob demanda, iPhone físico | local, PR, sob demanda antes de release | Sem SLA contínuo nem `XCTest measure` no MVP (uso pessoal) |

"Roda em": local (pré-commit ou sob demanda), PR (CI bloqueante), deploy (smoke pós-deploy), nightly (agendado).

## 3. Testes do projeto inteiro
- Estático: `swiftlint --strict` + compilador Swift 6 com warnings relevantes + `gitleaks`, no `lefthook.yml` e no CI.
- Smoke: No primeiro job do CI: `xcodegen generate`, build limpo e suíte unitária verde. Após instalar no iPhone físico via Xcode: smoke manual dos fluxos do MVP (cadastrar produto, ver lista com último preço, abrir gráfico de histórico, editar preço-alvo e remover produto).
- Regressão: a suíte completa roda em todo PR. Bug corrigido entra com teste que falha antes da correção, no mesmo PR.
- Aceitação: cada história do `PRD.md` tem ao menos um teste automatizado e uma checagem manual em aparelho físico iOS ligados ao critério de aceite. Mapa em [Rastreabilidade](#5-rastreabilidade).
- Exploratório: antes de fechar cada marco (ex.: Semana 1 com 5 produtos reais), charter de 30 min no iPhone físico e no Mac cobrindo cadastro, atualização da lista, edição de preço-alvo, remoção, gráfico, modo claro/escuro e comportamento sem internet.
- Não funcionais: desempenho (sem `XCTest measure` no MVP; verificação manual de fluidez e Instruments sob demanda), segurança (`gitleaks` + revisão de entitlements, Supabase Auth e Keychain), acessibilidade (`XCUITest performAccessibilityAudit` + Accessibility Inspector + Dynamic Type), compatibilidade (iOS 17+ em iPhone físico e macOS 14+).

## 4. Regras
- Cada teste no nível mais baixo que pega o defeito; sem repetir caso de borda entre níveis.
- Teste de regra de negócio nasce antes ou junto do código (TDD, `/tdd`).
- Dependência externa nunca é real nos testes automatizados de PR: usar fake, stub ou servidor de teste. Produção nunca.
- Dados de teste: fixtures JSON estáticas alinhadas a `../rastreador-coletor/docs/API.md` e `DATA.md` (incluindo a view `products_with_last_price`), sem dado pessoal real.
- Flaky: corrigir ou quarentenar com issue em até 1 semana; nunca reexecutar até passar.
- Cobertura: sem gate de cobertura no MVP.
- Teste visual/E2E de tela referencia o protótipo aprovado em `design/telas.md` e usa prints do simulador revisados manualmente (sem `swift-snapshot-testing`).
- Dispositivo físico iOS: nenhuma tarefa que altere o app iOS é fechada sem teste manual em iPhone físico (instalação direta pelo Xcode; decisão registrada em `docs/decisoes.md`).

## 5. Rastreabilidade

| História (PRD) | Critério de aceite | Teste(s) | Nível |
|---|---|---|---|
| US-01 | Dado uma URL válida da Kabum e um preço-alvo positivo, quando o usuário envia o formulário de cadastro, então o produto é gravado no Supabase e passa a aparecer na lista; dado URL inválida, de loja fora da onda 1 ou preço não positivo, então o app exibe erro acionável sem enviar a requisição. | `RastreadorPrecosTests/AddProductViewModelTests.swift`, `RastreadorPrecosUITests/AddProductFlowTests.swift`, checagem manual em iPhone físico | unitário, integração, E2E/UI, manual em aparelho |
| US-02 | Dado produtos cadastrados no Supabase, quando o usuário abre a tela principal, então vê cada produto com último preço (via view `products_with_last_price`), preço-alvo e indicação clara quando o preço está abaixo do alvo; sem produtos exibe estado vazio com atalho para cadastrar; em falha de rede exibe estado de erro com opção de tentar novamente. | `RastreadorPrecosTests/ProductListViewModelTests.swift`, `RastreadorPrecosTests/SupabaseContractTests.swift`, `RastreadorPrecosUITests/ProductListFlowTests.swift`, checagem manual em iPhone físico | unitário, contrato, E2E/UI, manual em aparelho |
| US-03 | Dado um produto com coletas gravadas no Supabase, quando o usuário seleciona o produto na lista, então o app exibe o gráfico temporal em Swift Charts com os pontos de preço e a linha de referência do preço-alvo; sem coletas ainda, exibe estado vazio explicando que aguarda a próxima coleta. | `RastreadorPrecosTests/PriceHistoryViewModelTests.swift`, `RastreadorPrecosUITests/PriceHistoryFlowTests.swift`, checagem manual em iPhone físico | unitário, integração, E2E/UI, manual em aparelho |
| US-04 | Dado um produto cadastrado, quando o usuário altera o preço-alvo para um valor positivo e confirma, então o novo preço-alvo é gravado no Supabase e atualizado na lista e no detalhe; quando o usuário confirma a remoção do produto, então o registro é excluído no Supabase e sai da lista. | `RastreadorPrecosTests/EditDeleteProductViewModelTests.swift`, `RastreadorPrecosUITests/EditDeleteProductFlowTests.swift`, checagem manual em iPhone físico | unitário, integração, E2E/UI, manual em aparelho |

## 6. Comandos

```bash
xcodegen generate                                                                                    # gera .xcodeproj a partir de project.yml
swiftlint --strict                                                                                   # estático
xcodebuild test -scheme RastreadorPrecos -destination 'platform=macOS'                               # unitário + integração + contrato (macOS)
xcodebuild test -scheme RastreadorPrecos -destination 'platform=iOS Simulator,name=iPhone 16'        # unitário + integração + contrato (iOS)
xcodebuild test -scheme RastreadorPrecosUITests -destination 'platform=macOS'                        # E2E/UI
```

## 7. Pronto (Definition of Done) para PR
- [ ] Testes novos ou alterados cobrem a mudança no nível certo
- [ ] Suíte completa verde no CI
- [ ] Bug corrigido tem teste de regressão
- [ ] Tela nova ou alterada tem protótipo aprovado e teste (E2E/visual/a11y) conforme a tabela da seção 2
- [ ] Alteração iOS validada manualmente em dispositivo físico antes de fechar a tarefa
- [ ] Este arquivo atualizado se a estratégia mudou

## Testes de UI

`xcodebuild test -scheme RastreadorPrecosUITests -destination 'platform=iOS Simulator,name=iPhone 17'` cobre entrar, listar, cadastrar (com erro de link), detalhar e remover com dados falsos (`-uiTestFakes`, só em Debug), anexando um print por passo. A auditoria de acessibilidade verifica área de toque, descrição e traits; contraste e Dynamic Type ficam para a revisão manual, porque as telas usam cores e fontes semânticas do sistema (mudança na estratégia aprovada em 2026-12-08). Os testes de UI rodam só localmente; o CI roda lint e testes de unidade/contrato no macOS.
