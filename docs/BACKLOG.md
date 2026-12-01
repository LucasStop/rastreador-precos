# Backlog — Rastreador de Preços

Fonte das issues iniciais. `~/.claude/templates/criar-issues.sh` lê este arquivo e cria uma issue por bloco `## `. Depois de criadas, a issue no GitHub é a fonte; este arquivo vira histórico.

Formato do bloco: `## título`, linhas de metadado (`id:` nome curto, `labels: a, b`, `pai: id` vira sub-issue do pai, `depende: id1, id2` vira "bloqueada por"), corpo em Markdown. Id que não existe (bloco removido no perfil) é ignorado. Uma issue por história do [PRD](PRD.md) (título `US-01: ...`, critério de aceite copiado) mais as de fundação abaixo. Issue grande demais para um PR vira duas.

Status: rascunho. Aprovado em AAAA-MM-DD <!-- trocar a data quando o Lucas aprovar a lista -->

## epic: Fundação
id: fundacao
labels: epic

Base do projeto antes de qualquer feature: esteira, estratégia de testes, arquitetura, design system, protótipos e contratos. Sub-issues abaixo.

## epic: MVP
id: mvp
labels: epic
depende: fundacao

Histórias do PRD. Cada sub-issue é uma história com critério de aceite.

## chore(ci): esteira de CI e lefthook rodando
id: ci
labels: fundacao
pai: fundacao

Rodar cada passo do CI localmente, `lefthook install`, ligar o CI no GitHub e marcar como obrigatório no ruleset. Ver `~/.claude/templates/esteira/README.md`.

Aceite: PR de teste passa no CI; commit com segredo é barrado pelo hook.

## docs(testing): estratégia de testes aprovada
id: testing
labels: fundacao
pai: fundacao

Revisar `docs/TESTING.md` (matriz do perfil), ajustar por risco e registrar `aprovada em AAAA-MM-DD`.

Aceite: `docs/TESTING.md` sem marcador de pendência e com aprovação datada.

## docs(architecture): arquitetura e partes aprovadas
id: architecture
labels: fundacao
pai: fundacao

Fechar `docs/ARCHITECTURE.md` (partes, fluxos, riscos) e registrar `aprovada em AAAA-MM-DD`.

Aceite: `docs/ARCHITECTURE.md` sem marcador de pendência e com aprovação datada.

## docs(design): design system aprovado
id: design
labels: fundacao, design
pai: fundacao
depende: architecture

Preencher `DESIGN.md` (tokens, tipografia, componentes, acessibilidade, microcopy) e registrar aprovação.

Aceite: `DESIGN.md` sem marcador de pendência e com aprovação datada.

## docs(design): prototipar e aprovar as telas
id: telas
labels: fundacao, design
pai: fundacao
depende: design

Um protótipo por tela do inventário em `design/telas.md` (lista de produtos com último preço, cadastro de URL e preço-alvo, edição de preço-alvo e remoção, detalhe com gráfico de histórico), cobrindo estados padrão, vazio, carregando e erro para iPhone e Mac, usando os tokens do `DESIGN.md`. Tela só vira issue de implementação depois de aprovada.

Aceite: toda tela do MVP com protótipo e data de aprovação em `design/telas.md`.

## chore(app): esqueleto XcodeGen para iOS e macOS
id: scaffold
labels: fundacao
pai: fundacao
depende: ci, testing, architecture

Criar `project.yml` (XcodeGen) em Swift 6 com targets/schemes `RastreadorPrecos` (iOS 17+ e macOS 14+), `RastreadorPrecosTests` e `RastreadorPrecosUITests`, dependência do SDK oficial `supabase-swift` (sem SwiftData), configuração do SwiftLint e carregamento de segredos fora do git (`.xcconfig.example` / Keychain).

Aceite: `xcodegen generate`, `swiftlint --strict` e `xcodebuild test -scheme RastreadorPrecos` passam no CI sem segredos commitados.

## feat(data): cliente Supabase e modelos validados pelo contrato
id: supabase-client
labels: fundacao
pai: fundacao
depende: scaffold

Implementar o cliente de leitura e escrita direta no Supabase (sem SwiftData no MVP) usando o SDK oficial `supabase-swift` atrás de protocolo (para troca por fake nos testes), com Supabase Auth numa conta única (Lucas) e RLS por usuário, seguindo o contrato em `../rastreador-coletor/docs/DATA.md` e `../rastreador-coletor/docs/API.md` (incluindo a view `products_with_last_price`). Incluir validação de DTOs nas bordas e testes de contrato com fixtures JSON.

Aceite: cliente lista produtos via `products_with_last_price`, busca histórico por produto, cadastra produto, edita preço-alvo e remove produto contra stubs/fixtures; todos os testes de contrato passam no CI sem acessar o Supabase real.

## US-01: Cadastrar produto com URL e preço-alvo
id: us-01
labels: feature
pai: mvp
depende: telas, supabase-client

Como usuário, quero cadastrar um produto informando a URL e o preço-alvo, para que o coletor passe a acompanhar o preço e me avise quando cair abaixo do alvo.

Critério de aceite (dado / quando / então): Dado uma URL válida da Kabum e um preço-alvo positivo, quando o usuário envia o formulário de cadastro, então o produto é gravado no Supabase e passa a aparecer na lista; dado URL inválida, de loja fora da onda 1 ou preço não positivo, então o app exibe erro acionável sem enviar a requisição.

Aceite: tela implementada conforme protótipo aprovado em `design/telas.md`, testes unitários da ViewModel + UI test verdes no CI e fluxo validado manualmente em iPhone físico e Mac.

## US-02: Listar produtos monitorados com último preço
id: us-02
labels: feature
pai: mvp
depende: telas, supabase-client

Como usuário, quero ver a lista de produtos cadastrados com o último preço coletado e o preço-alvo, para acompanhar rapidamente quais itens atingiram o valor desejado.

Critério de aceite (dado / quando / então): Dado produtos cadastrados no Supabase, quando o usuário abre a tela principal, então vê cada produto com último preço (via view `products_with_last_price`), preço-alvo e indicação clara quando o preço está abaixo do alvo; sem produtos exibe estado vazio com atalho para cadastrar; em falha de rede exibe estado de erro com opção de tentar novamente.

Aceite: tela implementada conforme protótipo aprovado em `design/telas.md`, cobrindo estados padrão, vazio, carregando e erro, com testes automatizados verdes no CI e validação manual em iPhone físico e Mac.

## US-03: Visualizar gráfico de histórico de preços do produto
id: us-03
labels: feature
pai: mvp
depende: us-02

Como usuário, quero abrir um produto e ver o gráfico do seu histórico de preços, para entender a evolução do valor em relação ao meu preço-alvo.

Critério de aceite (dado / quando / então): Dado um produto com coletas gravadas no Supabase, quando o usuário seleciona o produto na lista, então o app exibe o gráfico temporal em Swift Charts com os pontos de preço e a linha de referência do preço-alvo; sem coletas ainda, exibe estado vazio explicando que aguarda a próxima coleta.

Aceite: tela de detalhe com Swift Charts implementada conforme protótipo aprovado em `design/telas.md`, com testes da ViewModel e UI test verdes no CI e validação manual em iPhone físico e Mac.

## US-04: Editar preço-alvo e remover produto cadastrado
id: us-04
labels: feature
pai: mvp
depende: us-02

Como usuário, quero editar o preço-alvo e remover um produto cadastrado, para ajustar minhas metas e parar de acompanhar itens que não me interessam mais.

Critério de aceite (dado / quando / então): Dado um produto cadastrado, quando o usuário altera o preço-alvo para um valor positivo e confirma, então o novo preço-alvo é gravado no Supabase e atualizado na lista e no detalhe; quando o usuário confirma a remoção do produto, então o registro é excluído no Supabase e sai da lista.

Aceite: fluxos de edição e remoção implementados conforme protótipo aprovado em `design/telas.md`, com testes da ViewModel e UI test verdes no CI e validação manual em iPhone físico e Mac.

## chore(mvp): validar 5 produtos reais por 3 dias no aparelho físico
id: validacao-mvp
labels: mvp
pai: mvp
depende: us-01, us-02, us-03, us-04

Cadastrar pelo menos 5 produtos reais na Kabum (incluindo cadeira ergonômica e estação de energia; Mercado Livre adiado para depois da onda 1), instalar no iPhone físico via Xcode, acompanhar as coletas por 3 dias seguidos no iPhone e no Mac e confirmar a chegada de alerta real via ntfy quando o preço cruzar o alvo.

Aceite: 5 produtos reais com 3 dias de histórico visível no gráfico no iPhone físico e alerta real recebido via ntfy (Definição de Pronto do brief).
