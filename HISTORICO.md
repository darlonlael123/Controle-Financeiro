# Histórico do Prumo

Lista cronológica do que foi feito na conversa original. Datas: 08/12/2026 e 14/12/2026 são as únicas confirmadas; os demais passos aconteceram entre elas, na ordem abaixo (**A CONFIRMAR** a data de cada um).

## v1 — Criação do app (início)
- Pedido: app de gastos no mesmo estilo do app de treino, baseado nas funcionalidades da planilha de controle financeiro (sem os valores) e na paleta lima/lavanda/menta/pêssego da imagem "auri".
- Entregue: `index.html` único, com 5 abas (Início, Extrato, Cartões, Planejar, Amigos prevista depois), primeira aba mostrando quanto pode gastar por dia, botão "+" para lançar gasto (crédito com cartão e parcelas, Pix, débito, dinheiro), receitas, reserva, gastos fixos, empréstimos, patrimônio, projeção, temas claro/escuro, ocultar valores, exportar/importar backup, dados de exemplo.
- Correções feitas durante o desenvolvimento: dados de exemplo pesados em crédito; texto estourando no gráfico de rosca; cartão destaque ilegível no escuro; aba "Lançamentos" renomeada para "Extrato"; erro de sintaxe (`const tot` duplicado → `frTot`); estouro horizontal no celular (`minmax(0,1fr)`); número do herói preso em R$0,00 (fallback com `setTimeout`) e rótulo errado quando acima do limite; toast movido para o topo para não cobrir o botão "+".

## v2 — Simulador de compra
- Pedido: em Planejar, simular uma compra (ex.: celular em 10x) e ver quanto sobra por mês.
- Bug relatado pelo usuário: nada aparecia sem cartão cadastrado → agora usa fechamento 25 / vencimento 5 com aviso. Resultado passou a renderizar em `#simout` (antes o re-render engolia o campo digitado).
- Adicionado botão **Limpar** da simulação.

## v3 — Aba Amigos e racha
- Pedido: cadastrar amigos, registrar o que devo/me devem (inclusive parcelado), levar isso em conta nos cálculos, e dividir despesas (ex.: Uber de R$ 40 com 3 pessoas). Botão "+" no canto inferior direito e 5ª aba "Amigos".
- Implementado: `friends`, `debts`, dívidas parceladas, saldo por amigo, racha ao lançar gasto (`syncSplit`).

## Publicação no GitHub (08/12/2026)
- Pedido: publicar no GitHub do usuário e entregar o link.
- `gh repo create` falhou (HTTP 403); repositório criado pelo Chrome do usuário (`Controle-Financeiro`), arquivo `index.html` enviado, GitHub Pages ligado (main, raiz). Link: https://darlonlael123.github.io/Controle-Financeiro/
- Combinado: a partir daí, atualizar o GitHub a cada atualização do app.
- Dúvidas respondidas: risco de perder dados (ficam só no aparelho; usar Exportar backup) e se gasto fixo precisa ser lançado no "+" (não: já é descontado do disponível; lançar duplicaria).

## v4 — "Já comprometido" nos cartões
- Pedido: informar valores já comprometidos nas próximas faturas (ex.: 100, 40, 20) sem criar compra falsa de R$ 500.
- Implementado `card.pre` (mapa mês→valor), itens sintéticos "Já comprometido (saldo inicial)", campo no cadastro do cartão (6 meses a partir da próxima fatura).

## v5 — Parcelar fatura
- Pedido: parcelar a fatura do cartão (entrada, valor da parcela, meses).
- Implementado `S.parc`, empréstimo "Fatura <cartão> parcelada", gasto de entrada, desfazer parcelamento.
- Feedback: o rótulo "Parcelas futuras" confundiu → renomeado "Nas faturas seguintes"; botão maior "Parcelar fatura" na folha do cartão, seletor de fatura; linha de versão em Ajustes (o celular do usuário mostrava versão antiga em cache).
- O usuário perguntou se virou "artefato": não, o app vive no GitHub Pages.

## v6 — Login e nuvem (Supabase), 14/12/2026
- Pedido: login e senha, dados em banco online, uso em vários celulares, mesmo `index.html`, sem perder nada; admin por tabela; script SQL idempotente; migração dos dados locais; funciona offline.
- Implementado: módulo `Cloud` (login, cadastro, esqueci minha senha, recuperação, sync com cache local, migração com conferência, painel admin), tabelas `profiles`, `app_admins`, `gastos_registros`, RLS, funções e triggers (ver `supabase/schema.sql`). "Carregar dados de exemplo" removido no modo nuvem.
- Testes: Postgres 16 real (SQL rodado duas vezes, RLS, conflito, tombstones, admin sem acesso a dados de terceiros); Playwright com Supabase simulado (dois celulares, 68 registros migrados e conferidos, offline, conflito, sair limpa cache); cálculos idênticos à versão sem nuvem.
- Primeiro teste ficou em `/teste/` do repositório; depois da aprovação o `index.html` principal foi substituído e a pasta removida.
- Painel do Supabase: tradução automática do Chrome quebrou a página; o SQL rodou mesmo assim. Um trecho que apareceu no editor (insert em `app_admins` + select), não escrito por mim, foi executado e é inofensivo (idempotente); o usuário foi avisado.
- Admin definido para a conta do dono via SQL (e-mail não registrado nestes arquivos).

## v7 — Projeto Supabase separado, 14/12/2026
- Problema: o Prumo compartilhava o projeto Supabase com o app de treino (contas misturadas; link de redefinição de senha abria o app de treino).
- O usuário criou o projeto `prumo` (ref `ogjsvnqmawuytuihrzho`), rodou o SQL nele, ajustou o repositório: nova URL e chave publishable, `storageKey` `sb-prumo-auth`, `legacyRead()` também varre caches `prumo.u.*` para oferecer o envio de dados da conta anterior. Site URL do projeto = link do GitHub Pages. Contas de admin criada/confirmada.
- Último commit conhecido na `main`: **872f75c** ("Prumo: oferece enviar dados locais da conta anterior ao entrar na conta nova"). Anteriores: aeb8148 (ajustes finais do parcelar fatura) → b24e8ff (cópia `teste/`) → cf2da41 (login e sincronização) → 1d718fd (projeto Supabase próprio, feito pelo usuário) → 872f75c.
- Usuário confirmou: "Testei e funcionou".
- Versão exibida em Ajustes: "Prumo · versão 14/12 · login e nuvem". O código mais recente desta conversa é **idêntico** ao publicado na `main` (conferido linha a linha); não há `index.html` mais novo para entregar.

## Passagem para o Claude Code
- O usuário vai continuar o projeto no Claude Code; este pacote (`CLAUDE.md`, `HISTORICO.md`, `BACKLOG.md`, `supabase/schema.sql`) foi gerado para isso.
