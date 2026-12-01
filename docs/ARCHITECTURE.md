# Arquitetura — Rastreador de Preços

Visão das partes do sistema e de como se conectam. Cada parte aqui ganha uma linha em [TESTING.md](TESTING.md). Decisões difíceis de reverter viram ADR em [adr/](adr/).
Parte com UI tem suas telas em [../design/telas.md](../design/telas.md).

Status: aprovada em 2026-12-01

## 1. Contexto
- O que o sistema faz: App nativo SwiftUI para iPhone e Mac que acompanha o preço de produtos escolhidos (como cadeira ergonômica e estação de energia). Permite cadastrar URL e preço-alvo, editar preço-alvo, remover produto, listar produtos com o último preço coletado e visualizar o histórico de preços em gráfico (Swift Charts). Não faz scraping: lê e grava direto no Supabase alimentado pelo repositório irmão `rastreador-coletor`, enquanto os alertas de queda de preço chegam pelo app ntfy no celular.
- Quem usa e quem integra: Uso pessoal (Lucas) no iPhone (iOS 17+) e Mac (macOS 14+). Integra com o Supabase gratuito (compartilhado com `rastreador-coletor`) via conta única no Supabase Auth com RLS por usuário. O envio de alertas via ntfy e a coleta agendada ficam fora deste repositório.
- Restrições: Prazo da Semana 1 (5 produtos reais monitorados por 3 dias seguidos com alertas reais); custo zero (Supabase gratuito e ntfy gratuito); Swift 6, iOS 17+ e macOS 14+ com projeto gerado por XcodeGen (`project.yml`, targets/schemes `RastreadorPrecos` e `RastreadorPrecosUITests`); primeira onda de lojas apenas Kabum (Mercado Livre adiado: conta sem permissão de app de desenvolvedor); sem SwiftData no MVP; sem scraping nem push próprio no app; sem dependência de Tailscale ou Mac ligado; teste obrigatório em dispositivo físico iOS antes de fechar tarefa.

## 2. Partes do sistema

Inventário. Marcar `-` quando a parte não existe.

| Parte | Responsabilidade | Tecnologia | Dono / pasta | Depende de | Dado sensível? |
|---|---|---|---|---|---|
| Interface (web / mobile / nativo) | Telas SwiftUI (lista com último preço, cadastro de link e preço-alvo, edição de preço-alvo e remoção, detalhe com gráfico de histórico) e tokens/componentes do design system | Swift 6, SwiftUI, Swift Charts (iOS 17+, macOS 14+) | `RastreadorPrecos/Views/`, `RastreadorPrecos/DesignSystem/` | Domínio / ViewModels | Não |
| API / backend | `-` (sem backend próprio; consome a API do Supabase documentada em `../rastreador-coletor/docs/API.md`) | - | - | - | - |
| Domínio / regras de negócio | ViewModels, validação de URL (aceita apenas Kabum na onda 1) e preço-alvo, formatação de moeda/datas e cálculo de estado em relação ao preço-alvo | Swift 6 (sem dependência de SwiftUI) | `RastreadorPrecos/Domain/`, `RastreadorPrecos/ViewModels/` | Persistência (protocolo) | Não |
| Persistência (banco, cache, arquivos) | Cliente de leitura e escrita direta no Supabase atrás de protocolo (para troca por fake nos testes); armazenamento seguro de sessão/credenciais; sem SwiftData no MVP | Swift 6, `supabase-swift`, Keychain | `RastreadorPrecos/Services/` | Integrações externas | Sim (credenciais e sessão) |
| Autenticação e permissões | Login via Supabase Auth numa conta única (Lucas) com RLS por usuário no Supabase | `supabase-swift` (Supabase Auth), Keychain | `RastreadorPrecos/Services/` | Integrações externas | Sim (chaves/tokens) |
| Integrações externas | Comunicação com o Supabase via SDK oficial `supabase-swift` (cadastro, edição de preço-alvo, remoção de produto, leitura da lista via view `products_with_last_price` e leitura do histórico). Contrato definido em `../rastreador-coletor/docs/DATA.md` e `../rastreador-coletor/docs/API.md` | Supabase (tier gratuito), `supabase-swift` | `RastreadorPrecos/Services/` | - | Sim (URL e chave do projeto) |
| Jobs, filas, agendamentos | `-` (workflow diário de coleta e disparo de alertas via ntfy ficam em `rastreador-coletor`) | - | - | - | - |
| CLI / automações | `-` (apenas geração de `.xcodeproj` via XcodeGen em tempo de build) | - | - | - | - |
| Dados / ETL / ML | `-` (extratores de loja ficam em `rastreador-coletor`) | - | - | - | - |
| Infra, deploy e observabilidade | Geração do projeto com XcodeGen (`RastreadorPrecos` e `RastreadorPrecosUITests`), lint/testes no GitHub Actions, logs locais com `OSLog` e instalação no Mac e iPhone físico via Xcode | XcodeGen, SwiftLint, GitHub Actions, `OSLog` | `project.yml`, `.github/workflows/` | - | Não |

## 3. Diagrama

```mermaid
flowchart LR
  U["Usuário (iPhone / Mac)"] --> UI["Interface (SwiftUI + Swift Charts)"]
  UI --> D["Domínio / ViewModels"]
  D --> P["Cliente Supabase (Protocolo)"]
  P --> SB[("Supabase (Contrato em rastreador-coletor)")]
  COL["rastreador-coletor (GitHub Actions)"] -.->|"grava preços"| SB
  COL -.->|"alerta abaixo do alvo"| NTFY["ntfy (app no celular)"]
```

## 4. Fluxos principais
- **Fluxo 1 — Cadastrar produto (US-01)**: Usuário informa URL do produto e preço-alvo na Interface -> ViewModel valida URL (aceita apenas Kabum na onda 1) e valor positivo -> Cliente Supabase (`supabase-swift`) grava o novo produto conforme `../rastreador-coletor/docs/API.md` -> Interface confirma e atualiza a lista.
- **Fluxo 2 — Consultar lista com último preço (US-02)**: Usuário abre o app -> ViewModel requisita os produtos e o último preço coletado via view `products_with_last_price` no Cliente Supabase -> Interface renderiza a lista com último preço, preço-alvo e destaque quando estiver abaixo do alvo (além dos estados carregando, vazio e erro com tentativa novamente).
- **Fluxo 3 — Visualizar gráfico de histórico (US-03)**: Usuário toca em um produto da lista -> ViewModel busca a série histórica de preços no Cliente Supabase -> Interface exibe o detalhe com gráfico em Swift Charts e linha de referência do preço-alvo.
- **Fluxo 4 — Editar preço-alvo e remover produto (US-04)**: Usuário edita o preço-alvo ou solicita a remoção de um produto -> ViewModel valida o novo valor positivo (na edição) ou exige confirmação (na remoção) -> Cliente Supabase atualiza ou remove o registro conforme `../rastreador-coletor/docs/API.md` -> Interface atualiza a lista e o detalhe.

## 5. Dados
- Entidades principais e relações: O modelo de dados, tabelas, a view `products_with_last_price` e o contrato de leitura/escrita vivem no repositório irmão em [../rastreador-coletor/docs/DATA.md](../rastreador-coletor/docs/DATA.md) e [../rastreador-coletor/docs/API.md](../rastreador-coletor/docs/API.md). Este repositório não redefine o esquema; apenas valida e converte os DTOs nas bordas para modelos Swift tipados.
- Retenção, backup e migração: Geridos no Supabase pelo `rastreador-coletor`. O app não executa migrações no banco remoto. Sem SwiftData no MVP: o app lê e grava direto no Supabase.

## 6. Segurança e privacidade
- Autenticação / autorização: Supabase Auth numa conta única (Lucas) com RLS por usuário no Supabase; sessão mantida no Keychain.
- Segredos: variáveis de ambiente / configuração local fora do git (`.xcconfig` ignorado ou Keychain), nunca no repositório. Lista em `.env.example` (ou `.xcconfig.example`).
- Dados pessoais e LGPD: Uso estritamente pessoal (um usuário). Armazena apenas URLs públicas de produtos, histórico de preços e preços-alvo; não coleta nem compartilha dados pessoais de terceiros.

## 7. Ambientes e deploy
- Ambientes: Local (Xcode em macOS, iOS Simulator e iPhone físico) e CI por PR no GitHub Actions. No MVP há uma única instância gratuita do Supabase; testes automatizados nunca chamam o Supabase real.
- Portas locais: N/A (app nativo; regra global de portas `3000`/`3001` aplica-se apenas a projetos web).
- Deploy: Mac em `~/Applications/RastreadorPrecos.app` (apagando `build.noindex/` e DerivedData após build); iPhone via instalação direta pelo Xcode em dispositivo físico (TestFlight fica para depois). Rollback: recompilar e reinstalar a versão do commit/tag anterior.

## 8. Qualidade e operação
- Estratégia de testes: [TESTING.md](TESTING.md).
- Observabilidade (logs, métricas, alertas): Logs locais via `OSLog` sem expor segredos ou chaves. Falhas de extração e alertas de queda de preço chegam via ntfy disparados pelo `rastreador-coletor` (indicador de falha da coleta no app fica para depois do MVP).
- Requisitos não funcionais com meta: Desempenho — carregamento assíncrono (`async/await`) sem travar a main thread; Disponibilidade — leitura sob demanda do Supabase com estado de erro claro e botão de tentar novamente quando offline; Acessibilidade — WCAG 2.2 AA, Dynamic Type e VoiceOver conforme `DESIGN.md`.

## 9. Riscos e dívida conhecida
- **Divergência de contrato com `rastreador-coletor`**: impacto de quebra na decodificação de preços ou cadastro; mitigação com validação estrita nas bordas e testes de contrato usando fixtures alinhadas a `../rastreador-coletor/docs/API.md` (incluindo a view `products_with_last_price`).
- **Indisponibilidade de rede ou Supabase**: impacto de lista ou gráfico indisponíveis; mitigação com tratamento explícito de erro e ação de tentar novamente.
- **Diferenças de layout entre iPhone e Mac**: impacto de usabilidade quebrada em uma plataforma; mitigação com protótipos aprovados em `design/telas.md`, revisão manual de prints e teste obrigatório em iPhone físico.
- **Extrator quebrado no coletor**: impacto de histórico desatualizado; mitigação exibindo a data da última coleta no app (indicador dedicado de falha fica para depois; alerta de quebra do extrator via ntfy é responsabilidade do `rastreador-coletor`).

## 10. Decisões (ADR)

| ADR | Decisão | Status |
|---|---|---|
| [0001](adr/0001-exemplo.md) | App nativo sem scraping; leitura/escrita no Supabase gratuito e alertas via ntfy (ver `docs/decisoes.md`) | proposta |
| `0002` (a registrar) | SDK oficial `supabase-swift`, Supabase Auth (conta única + RLS por usuário), leitura/escrita direta sem SwiftData no MVP e onda 1 apenas Kabum | proposta |
