# Arquitetura — Rastreador de Preços

Visão das partes do sistema e de como se conectam. Cada parte aqui ganha uma linha em [TESTING.md](TESTING.md). Decisões difíceis de reverter viram ADR em [adr/](adr/).
Parte com UI tem suas telas em [../design/telas.md](../design/telas.md).

Status: rascunho (aprovada em AAAA-MM-DD)

## 1. Contexto
- O que o sistema faz: App nativo SwiftUI para iPhone e Mac que acompanha o preço de produtos escolhidos (como cadeira ergonômica e estação de energia). Permite cadastrar URL e preço-alvo, listar produtos com o último preço coletado e visualizar o histórico de preços em gráfico (Swift Charts). Não faz scraping: lê e grava dados no Supabase alimentado pelo repositório irmão `rastreador-coletor`, enquanto os alertas de queda de preço chegam pelo app ntfy no celular.
- Quem usa e quem integra: Uso pessoal (Lucas) no iPhone (iOS 17+) e Mac (macOS 14+). Integra com o Supabase gratuito (compartilhado com `rastreador-coletor`). O envio de alertas via ntfy e a coleta agendada ficam fora deste repositório.
- Restrições: Prazo da Semana 1 (5 produtos reais monitorados por 3 dias seguidos com alertas reais); custo zero (Supabase gratuito e ntfy gratuito); iOS 17+ e macOS 14+ com projeto gerado por XcodeGen (`project.yml`); primeira onda de lojas em Kabum e Mercado Livre; sem scraping nem push próprio no app; sem dependência de Tailscale ou Mac ligado; teste obrigatório em dispositivo físico iOS antes de fechar tarefa.

## 2. Partes do sistema

Inventário. Marcar `-` quando a parte não existe.

| Parte | Responsabilidade | Tecnologia | Dono / pasta | Depende de | Dado sensível? |
|---|---|---|---|---|---|
| Interface (web / mobile / nativo) | Telas SwiftUI (lista com último preço, cadastro de link e preço-alvo, detalhe com gráfico de histórico) e tokens/componentes do design system | SwiftUI, Swift Charts (iOS 17+, macOS 14+) | `<PREENCHER: App>/Views/`, `<PREENCHER: App>/DesignSystem/` | Domínio / ViewModels | Não |
| API / backend | `-` (sem backend próprio; consome a API do Supabase documentada em `../rastreador-coletor/docs/API.md`) | - | - | - | - |
| Domínio / regras de negócio | ViewModels, validação de URL e preço-alvo, formatação de moeda/datas e cálculo de estado em relação ao preço-alvo | Swift (sem dependência de SwiftUI) | `<PREENCHER: App>/Domain/`, `<PREENCHER: App>/ViewModels/` | Persistência (protocolo) | Não |
| Persistência (banco, cache, arquivos) | Cliente de leitura e escrita no Supabase atrás de protocolo (para troca por fake nos testes); armazenamento seguro de credenciais; cache local opcional em SwiftData (`<PREENCHER: confirmar se entra no MVP>`) | Swift, Keychain, `<PREENCHER: URLSession ou supabase-swift; SwiftData se usado>` | `<PREENCHER: App>/Services/` | Integrações externas | Sim (credenciais de acesso) |
| Autenticação e permissões | `<PREENCHER: definir se usa anon key + RLS ou Supabase Auth>` | Supabase, Keychain | `<PREENCHER: App>/Services/` | Integrações externas | Sim (chaves/tokens) |
| Integrações externas | Comunicação com o Supabase (cadastro de produto, leitura da lista com último preço e leitura do histórico). Contrato definido em `../rastreador-coletor/docs/DATA.md` e `../rastreador-coletor/docs/API.md` | Supabase (tier gratuito) | `<PREENCHER: App>/Services/` | - | Sim (URL e chave do projeto) |
| Jobs, filas, agendamentos | `-` (workflow diário de coleta e disparo de alertas via ntfy ficam em `rastreador-coletor`) | - | - | - | - |
| CLI / automações | `-` (apenas geração de `.xcodeproj` via XcodeGen em tempo de build) | - | - | - | - |
| Dados / ETL / ML | `-` (extratores de loja ficam em `rastreador-coletor`) | - | - | - | - |
| Infra, deploy e observabilidade | Geração do projeto com XcodeGen, lint/testes no GitHub Actions, logs locais com `OSLog` e instalação no Mac e iPhone físico | XcodeGen, SwiftLint, GitHub Actions, `OSLog` | `project.yml`, `.github/workflows/` | - | Não |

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
- **Fluxo 1 — Cadastrar produto (US-01)**: Usuário informa URL do produto e preço-alvo na Interface -> ViewModel valida URL e valor positivo -> Cliente Supabase grava o novo produto conforme `../rastreador-coletor/docs/API.md` -> Interface confirma e atualiza a lista.
- **Fluxo 2 — Consultar lista com último preço (US-02)**: Usuário abre o app -> ViewModel requisita os produtos e o último preço coletado ao Cliente Supabase -> Interface renderiza a lista com último preço, preço-alvo e destaque quando estiver abaixo do alvo (além dos estados carregando, vazio e erro com tentativa novamente).
- **Fluxo 3 — Visualizar gráfico de histórico (US-03)**: Usuário toca em um produto da lista -> ViewModel busca a série histórica de preços no Cliente Supabase -> Interface exibe o detalhe com gráfico em Swift Charts e linha de referência do preço-alvo.

## 5. Dados
- Entidades principais e relações: O modelo de dados, tabelas e contrato de leitura/escrita vivem no repositório irmão em [../rastreador-coletor/docs/DATA.md](../rastreador-coletor/docs/DATA.md) e [../rastreador-coletor/docs/API.md](../rastreador-coletor/docs/API.md). Este repositório não redefine o esquema; apenas valida e converte os DTOs nas bordas para modelos Swift tipados.
- Retenção, backup e migração: Geridos no Supabase pelo `rastreador-coletor`. O app não executa migrações no banco remoto. Caso SwiftData seja usado apenas como cache local, deve ser descartável e reconstruível a partir do Supabase.

## 6. Segurança e privacidade
- Autenticação / autorização: `<PREENCHER: definir se o app usa chave anon com RLS ou Supabase Auth>`.
- Segredos: variáveis de ambiente / configuração local fora do git (`.xcconfig` ignorado ou Keychain), nunca no repositório. Lista em `.env.example` (ou `.xcconfig.example`).
- Dados pessoais e LGPD: Uso estritamente pessoal (um usuário). Armazena apenas URLs públicas de produtos, histórico de preços e preços-alvo; não coleta nem compartilha dados pessoais de terceiros.

## 7. Ambientes e deploy
- Ambientes: Local (Xcode em macOS, iOS Simulator e iPhone físico) e CI por PR no GitHub Actions. No MVP há uma única instância gratuita do Supabase; testes automatizados nunca chamam o Supabase real.
- Portas locais: N/A (app nativo; regra global de portas `3000`/`3001` aplica-se apenas a projetos web).
- Deploy: Mac em `~/Applications/<PREENCHER: App>.app` (apagando `build.noindex/` e DerivedData após build); iPhone via Xcode em dispositivo físico (`<PREENCHER: sideload pessoal ou TestFlight>`). Rollback: recompilar e reinstalar a versão do commit/tag anterior.

## 8. Qualidade e operação
- Estratégia de testes: [TESTING.md](TESTING.md).
- Observabilidade (logs, métricas, alertas): Logs locais via `OSLog` sem expor segredos ou chaves. Falhas de extração e alertas de queda de preço chegam via ntfy disparados pelo `rastreador-coletor`.
- Requisitos não funcionais com meta: Desempenho — carregamento assíncrono (`async/await`) sem travar a main thread; Disponibilidade — leitura sob demanda do Supabase com estado de erro claro e botão de tentar novamente quando offline; Acessibilidade — WCAG 2.2 AA, Dynamic Type e VoiceOver conforme `DESIGN.md`.

## 9. Riscos e dívida conhecida
- **Divergência de contrato com `rastreador-coletor`**: impacto de quebra na decodificação de preços ou cadastro; mitigação com validação estrita nas bordas e testes de contrato usando fixtures alinhadas a `../rastreador-coletor/docs/API.md`.
- **Indisponibilidade de rede ou Supabase**: impacto de lista ou gráfico indisponíveis; mitigação com tratamento explícito de erro e ação de tentar novamente (e cache local se aprovado).
- **Diferenças de layout entre iPhone e Mac**: impacto de usabilidade quebrada em uma plataforma; mitigação com protótipos aprovados em `design/telas.md`, revisão de prints e teste obrigatório em iPhone físico.
- **Extrator quebrado no coletor**: impacto de histórico desatualizado; mitigação exibindo a data da última coleta no app (alerta de quebra do extrator é responsabilidade do `rastreador-coletor`).

## 10. Decisões (ADR)

| ADR | Decisão | Status |
|---|---|---|
| [0001](adr/0001-exemplo.md) | App nativo sem scraping; leitura/escrita no Supabase gratuito e alertas via ntfy (ver `docs/decisoes.md`) | proposta |
| `<PREENCHER: 0002>` | Cliente Supabase (`URLSession` vs `supabase-swift`), autenticação e uso de SwiftData no MVP | proposta |

## Questões em aberto
- Usar SwiftData como cache local no MVP ou ler e gravar direto no Supabase para manter o MVP mais simples (YAGNI)?
- Consumir o Supabase via chamadas HTTP diretas (`URLSession` + PostgREST) ou via SDK oficial `supabase-swift`?
- Como será a autenticação/proteção no Supabase (chave `anon` + RLS simples ou login via Supabase Auth)?
- Qual o nome exato do app/target e dos schemes no XcodeGen (ex.: `RastreadorPrecos`), a versão do Swift (ex.: Swift 6) e a forma de distribuição no iPhone (instalação direta pelo Xcode ou TestFlight)?
- O app deve validar no cadastro se a URL pertence às lojas suportadas na onda 1 (Kabum e Mercado Livre) ou aceitar qualquer URL válida e deixar a validação de loja para o coletor?
- Confirmar se a onda 1 de lojas é Kabum e Mercado Livre (escopo atual) ou Kabum, Pichau e Terabyte (como registrado em `docs/decisoes.md`).
