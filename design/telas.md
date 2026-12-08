# Inventário de telas — Rastreador de Preços

Fluxo e regras em [README.md](README.md). Tela só vai para desenvolvimento com status `aprovada`.

| ID | Tela / fluxo | História (PRD) | Estados prototipados | Protótipo | Status | Aprovada em | Notas |
|---|---|---|---|---|---|---|---|
| B00 | Identidade visual: logo ou ícone, paleta e tipografia (`DESIGN.md` §1 e `brand/`) | todas | ícone do app | [Figma, página Brand](https://www.figma.com/design/drNfD03XbfsHaAbIomRH1y?node-id=13-123) | implementada | 2026-12-08 | ícone A (etiqueta em queda) escolhido entre 3; paleta e tipografia nativas Apple, então T01 a T04 seguem valendo |
| T01 | Entrar (conta única Supabase) | — | padrão | [Figma](https://www.figma.com/design/drNfD03XbfsHaAbIomRH1y) | implementada | 2026-12-01 | conferida no iPhone em 2026-12-08 |
| T02 | Lista de produtos | US-02 | padrão, vazio | [Figma](https://www.figma.com/design/drNfD03XbfsHaAbIomRH1y) | implementada | 2026-12-01 | conferida no iPhone em 2026-12-08 |
| T03 | Adicionar produto (sheet; reaproveitado no Editar) | US-01, US-04 | padrão, erro de URL | [Figma](https://www.figma.com/design/drNfD03XbfsHaAbIomRH1y) | implementada | 2026-12-01 | conferida no iPhone em 2026-12-08 |
| T04 | Detalhe do produto com gráfico | US-03, US-04 | padrão | [Figma](https://www.figma.com/design/drNfD03XbfsHaAbIomRH1y) | implementada | 2026-12-01 | conferida no iPhone em 2026-12-08 |

Estados: padrão, vazio, carregando, erro (marcar os que se aplicam e foram prototipados).
Status: rascunho, em revisão, aprovada, implementada.

## Fluxos

| Fluxo | Telas | Protótipo navegável | Status |
|---|---|---|---|
| Primeiro acesso e cadastro de produto | T01, T02, T03 | [Figma](https://www.figma.com/design/drNfD03XbfsHaAbIomRH1y) | aprovada |
| Acompanhar e editar produto | T02, T04, T03 | [Figma](https://www.figma.com/design/drNfD03XbfsHaAbIomRH1y) | aprovada |

Desvio do protótipo (2026-12-08): os textos de alerta dizem "notificação" e "chegar ao alvo", porque o coletor avisa por ntfy quando o preço é menor ou igual ao alvo; o protótipo dizia "e-mail" e "abaixo". O texto também não cita o horário "09:00", e o selo "abaixo do alvo" aparece com preço igual ao alvo. Desvios aprovados em 2026-12-08. T01 a T04 seguem os componentes nativos, sem cópia pixel a pixel.

Notas: Remover produto usa `confirmationDialog` nativo. Selo "abaixo do alvo" sempre com seta e texto, nunca só cor.
