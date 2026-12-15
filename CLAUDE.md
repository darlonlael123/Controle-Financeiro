# Prumo — controle financeiro pessoal

> Leia este arquivo inteiro antes de mexer no código. Ele foi escrito para quem vai continuar o projeto sem ter visto a conversa original. Onde algo não estava claro, está marcado **A CONFIRMAR**.

## 1. O que é e para quem é

- **Nome do app:** Prumo (título da página: "Prumo · Controle financeiro"). Repositório: `Controle-Financeiro`.
- **Para que serve:** app pessoal de finanças feito para uso no **celular** (adicionado à tela inicial). A tela principal responde a uma pergunta: *"quanto eu posso gastar por dia, depois de pagar todas as contas do mês?"*. Ele também controla cartões de crédito (faturas e parcelas), gastos fixos, empréstimos, reserva, patrimônio, dívidas com amigos e racha de despesas.
- **Para quem:** uso pessoal do **Darlon** (dono do repositório `darlonlael123`; trabalha na área de contratos da Prime Energy). É um app de um único usuário-dono, mas com login para ele usar em vários celulares e permitir que outras pessoas criem conta própria (cada uma só vê os próprios dados).
- **Origem:** foi modelado a partir da planilha de controle financeiro do Darlon (só as funcionalidades, nunca os valores) e do app de treino dele (`App-de-Treino`, outro projeto, mesma forma de publicar). Idioma da interface e do dono: **português do Brasil**.

## 2. Regras rápidas de trabalho (leia primeiro)

1. O app inteiro é **um único arquivo `index.html`** na raiz. **Nunca renomeie** (o GitHub Pages e o fluxo de atualização dependem desse nome).
2. Não há build, nem npm, nem framework. Edite o `index.html` direto.
3. Fale com o usuário em português do Brasil, em frases curtas e passos simples. Ele é leigo em programação.
4. **Nunca** digite senhas por ele, nunca peça nem use `service_role`/chave secret do Supabase, nunca coloque e-mail pessoal dele no código do app.
5. Antes de subir mudanças grandes (login, banco, migração de dados), mostre resumo e espere a aprovação dele. Veja a seção 9 para a regra completa de publicação.
6. Qualquer mudança que mexa em cálculo deve ser conferida contra o app de exemplo (ver seção 11).

## 3. Stack e arquitetura

- **HTML + CSS + JavaScript puro** em um arquivo. Sem bibliotecas, exceto:
  - `@supabase/supabase-js@2` via CDN (`https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/dist/umd/supabase.js`), carregado por `<script src>` no `<head>`.
  - Fonte **Inter** via Google Fonts (com fallback para fontes do sistema).
- Gráficos (anel, rosca, barras empilhadas, projeção) são **SVG feitos à mão**, sem biblioteca.
- Dados em memória no objeto global `S`; persistência local em `localStorage` (cache) e na nuvem (Supabase). Ver seções 4 e 5.
- Tema claro/escuro/automático e modo "ocultar valores" (desfoque).

### Ordem das seções dentro do `index.html`

Durante o desenvolvimento o arquivo era montado a partir de 6 pedaços concatenados (isso só existia no ambiente da conversa e **não está no repositório**; o `index.html` é a única fonte de verdade). A ordem lógica dentro dele é:

| Bloco | Conteúdo |
|---|---|
| `<head>` + `<style>` | meta tags, favicon, tokens de design (`:root`), todo o CSS, CSS do login (`#auth`, `#cmodal`) |
| Núcleo (`/* ---------- estado ---------- */` etc.) | utilitários (`uid`, `r2`, `fmt`, `ymd`...), ícones (`IC`/`ic()`), categorias, `defaults()`, `load()/save()`, `mutate()`, ciclo financeiro, parcelas (`firstDue`, `installmentsOf`), `dv()`, `cardStats`, `summary()`, `bills()`, `projection()`, `netWorth()`, amigos (`debtInst`, `friendBalance`) |
| Nuvem (`/* Nuvem: login... */`) | constantes `SB_URL`/`SB_KEY`, `flatten`, objeto `Cloud` (login, diff, push, pull), migração de dados locais (`legacyRead/legacyPrompt/legacyUpload`), telas de login (`authView`, `authSubmit`), `cloudBlock()` e `shAdmin()` |
| Views | gráficos, barra superior, barra de navegação, `viewHome`, `viewTx`, `viewCards`, `viewPlan` (simulador, fixos, empréstimos, reserva, faturas futuras, patrimônio), `viewFriends` |
| Sheets (folhas inferiores) | infraestrutura (`renderSheet`, `closeSheet`, `ask`), lançamento (`shTx`, `saveTx`), cartão, parcelar fatura (`shParcFat`, `saveParc`, `undoParc`), fixo, empréstimo, ajustes, onboarding, export/import, amigos e dívidas |
| App | objeto de ações `A` (cada `data-a="..."` no HTML chama `A.<nome>`), delegação de eventos, `boot()`, `Cloud.start()` no final |

- **Navegação:** 5 abas na barra inferior flutuante: Início, Extrato, Cartões, Planejar, Amigos. Botão **+** flutuante (FAB) no canto inferior direito, acima da barra.
- **Padrão de interface:** HTML gerado por funções que retornam *template strings*; eventos por delegação (`data-a`, `data-f`, `data-s`). Folhas (bottom sheets) usam `UI.sheet = {type:...}` + `renderSheet()`.
- **Gancho de depuração:** `window.__prumo` expõe `S`, `Cloud`, `summary`, `bills`, `netWorth`, `projection`, `cardStats`, `installmentsOf`, `currentKey`, `UI`, `render`, `flatten`. Usado pelos testes.

### Hospedagem e deploy

- Repositório: `https://github.com/darlonlael123/Controle-Financeiro` (público), branch `main`.
- **GitHub Pages:** Settings → Pages → *Deploy from a branch* → `main` / raiz. URL do app: **https://darlonlael123.github.io/Controle-Financeiro/**
- **Deploy = commit do `index.html` na `main`.** O Pages publica sozinho em ~1 minuto. Não existe CI.
- O repositório deve conter só `index.html` (e agora estes arquivos de documentação, o `supabase/schema.sql` e, se quiser, `tests/`). Houve uma pasta `teste/` com cópia de homologação; foi removida.
- Para conferir se publicou: abra a URL, vá em **Ajustes** e leia a última linha ("Prumo · versão ..."). **Atualize esse texto de versão a cada release** (está em `shSettings`, perto de "Apagar todos os dados"). Isso evitou confusão de cache no celular.
- Cache no celular: o app não tem service worker, então o navegador pode servir a versão antiga por um tempo. Orientação ao usuário: fechar o app por completo, reabrir; se persistir, abrir o link no navegador e puxar para recarregar.

## 4. Supabase

### Projeto

- **Projeto atual do Prumo:** `prumo` (organização do usuário, plano grátis), ref `ogjsvnqmawuytuihrzho`, URL `https://ogjsvnqmawuytuihrzho.supabase.co`. A chave **publishable** (pública por desenho, protegida por RLS) está na constante `SB_KEY` do `index.html`.
- **Histórico:** no começo o Prumo usava o mesmo projeto do app de treino (`meus-apps`, ref `rdudyctrheojeogoabub`). Isso compartilhava contas e senhas e o link de "esqueci minha senha" caía no app de treino (o *Site URL* do projeto apontava para o treino). O usuário então criou um projeto separado só para o Prumo e rodou o SQL nele (relato do usuário; feito fora do fluxo desta conversa). O app de treino continua no projeto antigo.
- **A CONFIRMAR:** que o projeto novo tem exatamente o conteúdo de `supabase/schema.sql` (tabelas, policies, funções, triggers). Rode a consulta de verificação da seção 4.5.
- **Sobras no projeto antigo (`meus-apps`)** deixadas pelo script do Prumo: tabela `gastos_registros` (vazia), funções `gastos_*`, e talvez `profiles`, `app_admins`, `is_app_admin`, trigger de profiles. `profiles`/`app_admins` podem estar sendo usadas pelo app de treino: **não apague sem conferir**. Ver BACKLOG.

### Tabelas (arquivo completo em `supabase/schema.sql`)

**`public.gastos_registros`** — onde ficam todos os dados financeiros. Uma linha por registro do app.

| Coluna | Tipo | Observação |
|---|---|---|
| `user_id` | uuid, not null, default `auth.uid()`, FK → `auth.users(id)` on delete cascade | dono da linha |
| `kind` | text, not null | tipo do registro (ver tabela abaixo) |
| `id` | text, not null | id do registro dentro do tipo (gerado no app) |
| `data` | jsonb, not null, default `{}` | conteúdo do registro, exatamente como o app usa |
| `deleted` | boolean, not null, default false | "lápide": exclusão sincronizada entre celulares |
| `updated_at` | timestamptz, not null, default `now()` | **relógio do aparelho** na hora da edição; decide conflitos |
| `synced_at` | timestamptz, not null, default `clock_timestamp()` | preenchido pelo trigger no servidor; usado como cursor de leitura |

Chave primária: `(user_id, kind, id)`. Índice: `(user_id, synced_at)`.

Valores de `kind` e o que cada um guarda:

| kind | id | data |
|---|---|---|
| `tx` | id do gasto | lançamento de gasto (ver seção 5) |
| `incomes` | id | receita |
| `cards` | id | cartão (inclui `pre`, saldo já comprometido) |
| `fixed` | id | gasto fixo |
| `loans` | id | empréstimo (inclui `inv` quando veio de parcelamento de fatura) |
| `reserve` | id | movimento da reserva |
| `friends` | id | amigo |
| `debts` | id | dívida com amigo |
| `snaps` | `key` do ciclo (`YYYY-MM`) | foto mensal do patrimônio |
| `paid` | chave do item pago (ex.: `fixed:<id>:<ciclo>`, `inv:<cartao>|<YYYY-MM>`, `loan:...`, `fd:<divida>:<n>`) | `{ "v": "<data YYYY-MM-DD em que foi marcado pago>" }` |
| `parc` | chave da fatura (`<cartao>|<YYYY-MM>`) | `{ loanId, txId }` do parcelamento |
| `settings` | `main` | objeto de configurações |

**`public.profiles`** (compartilhada por desenho): `id` uuid PK → `auth.users`, `email` text, `created_at` timestamptz. Preenchida por trigger no cadastro.

**`public.app_admins`**: `user_id` uuid PK → `auth.users`. Quem está aqui é admin. É preenchida **só por SQL**, pelo dono.

### Segurança (RLS)

- RLS **ligada** nas 3 tabelas.
- `gastos_registros`: 4 policies (select/insert/update/delete) para `authenticated`, todas com `user_id = auth.uid()`. Um usuário nunca lê nem grava linha de outro (testado em Postgres real).
- `profiles`: `select` para `authenticated` onde `id = auth.uid() OR public.is_app_admin()`. Sem policy de insert/update/delete para o app (só o trigger escreve).
- `app_admins`: `select` onde `user_id = auth.uid()` (serve para o app saber se o usuário logado é admin). Sem escrita pelo app.
- **O admin NÃO lê `gastos_registros` de ninguém.** Só vê a lista de usuários (`profiles`). Só mude isso se o usuário pedir.

### Funções e triggers

- `public.is_app_admin()` — `security definer`, `search_path=''`, `stable`; retorna se `auth.uid()` está em `app_admins`. Execute só para `authenticated`.
- `public.handle_new_user_profile()` — `security definer`; insere em `profiles` (`on conflict do nothing`).
- Trigger `on_auth_user_created_profile` em `auth.users` (after insert). O script só cria se ainda não existir trigger com "profile" no nome em `auth.users`.
- `public.gastos_set_synced_at()` + trigger `gastos_registros_synced_at` (before insert/update): grava `synced_at = clock_timestamp()`.
- `public.gastos_sync_upsert(rows jsonb) returns integer` — `security invoker` (a RLS vale). Insere/atualiza várias linhas de uma vez. **Regra de conflito: só sobrescreve se o `updated_at` recebido for maior que o existente.** Limita `updated_at` a `now() + 5 minutos` (proteção contra relógio errado). Retorna quantas linhas foram aplicadas. Cada lote deve ter chaves `(kind,id)` únicas.

### Login (Supabase Auth, e-mail + senha)

- Telas no próprio app (`authView`): **Entrar**, **Criar conta**, **Esqueci minha senha**, **Nova senha** (depois do link do e-mail). Senha mínima 8 caracteres (regra do app; o Supabase aceita 6).
- `storageKey` da sessão: **`sb-prumo-auth`** (isolada do app de treino). Sessão persiste no celular (`persistSession`, `autoRefreshToken`).
- *Confirm email* está **ligado** no projeto antigo; no projeto novo, o usuário relatou conta "confirmada por e-mail". **A CONFIRMAR** o estado atual dessa opção no projeto `prumo`. O e-mail padrão do Supabase tem limite baixo de envios por hora.
- **Site URL** do projeto novo: `https://darlonlael123.github.io/Controle-Financeiro/` (é para onde o link de redefinição volta). Redirect URLs: **A CONFIRMAR** (o projeto antigo tinha o curinga `https://darlonlael123.github.io/**`).
- Tratamento de e-mail já cadastrado no signup, erro "credenciais inválidas", limite de tentativas e "mesma senha" em `authSubmit`.
- Recuperação de senha: detecta `type=recovery` na URL antes de criar o cliente (para não entrar direto no app) e mostra o formulário de nova senha.

### Admin

- Admin = existe linha em `app_admins` com o `user_id` da pessoa. **Nunca** por flag no navegador nem por e-mail fixo no código.
- Tornar alguém admin (feito só pelo dono, no SQL Editor, depois da pessoa criar a conta): ver o último bloco de `supabase/schema.sql` (troque o e-mail).
- No app: `Cloud.checkAdmin()` consulta `app_admins`; se houver linha, **Ajustes → Conta → Painel admin** lista `profiles` (e-mail e data de criação) e a contagem. Remover usuário de vez só pelo painel do Supabase (Authentication → Users); o app não faz isso (exigiria `service_role`, proibido).

### Como a sincronização funciona (`Cloud`)

1. `save()` (núcleo) grava o cache local `localStorage['prumo.u.<userId>']` e chama `Cloud.changed()`.
2. `diff()` transforma `S` em um mapa `kind:id → valor` (`flatten`), calcula um hash (cyrb53) de cada valor e compara com o *shadow* guardado em `localStorage['prumo.sync.<userId>']` (`{shadow, ts, dirty, cursor}`). O que mudou recebe `ts = agora` e entra em `dirty`; o que sumiu vira lápide (`shadow = 'del'`).
3. `push()` (com atraso de 1,5 s) envia até 200 registros por vez via RPC `gastos_sync_upsert`. Só limpa `dirty` se o `ts` não mudou durante o envio. Funciona offline: fica pendente e reenvia ao voltar a rede (`online`), ao voltar para a aba (`visibilitychange`) e a cada 45 s.
4. `pull()` busca `gastos_registros` com `synced_at > cursor - 2 min` (sobreposição de segurança), em páginas de 1000, e aplica cada linha com `applyRow` **somente se `updated_at` remoto > `ts` local** (mais recente vence). Linhas `deleted=true` removem o registro local.
5. Cache sem arquivo de controle (`prumo.sync.*` ausente) é tratado como não autoritativo (`ts = 1`), para não sobrescrever a nuvem com dados velhos.
6. Primeiro login em um aparelho sem cache: puxa tudo da nuvem **antes** de qualquer `diff`.
7. **Migração de dados antigos** (`legacyPrompt`): procura dados locais em `prumo.v1` (formato antigo, sem login) e em `prumo.u.<outroId>` (contas anteriores neste aparelho); oferece "Encontrei dados salvos neste celular. Enviar para a sua conta?". Envia com `updated_at` = `ts` do registro quando existe, senão **1 ms (o mais antigo possível, para nunca sobrescrever algo já na nuvem)**; depois baixa tudo e confere que cada chave enviada existe na nuvem. **Nunca apaga os dados locais**; o usuário apaga manualmente em Ajustes → Conta ("Apagar dados antigos deste celular", que remove só `prumo.v1`).
8. Telas escondidas em modo nuvem: "Carregar dados de exemplo" e o botão de exemplo do onboarding foram **removidos** (poluiriam a conta real).
9. Ações que afetam a conta inteira em todos os celulares: Importar backup (substitui tudo), Apagar todos os dados. Os textos de confirmação dizem isso.
10. `theme` e `hide` (ocultar valores) ficam em `settings` e portanto também sincronizam entre aparelhos.

## 5. Modelo de dados local (`S`)

```
S = {
  v: 1,
  settings: { name, payday (dia do recebimento), salary, reserveGoal, theme ('auto'|'light'|'dark'), hide,
              invest, otherDebt, onboarded, categories:[{name,icon,tint}], methods:[...], incomeTypes:[...] },
  cards:    [{ id, name, limit, closing (dia de fechamento), due (dia de vencimento), kind (cor), pre:{ 'YYYY-MM': valor } }],
  tx:       [{ id, ts, date 'YYYY-MM-DD', desc, cat, sub, amount, method ('Crédito'|'Pix'|'Débito'|'Dinheiro'|...),
               cardId, n (parcelas), cur (parcela atual na compra), note, sp (nº de amigos no racha) }],
  incomes:  [{ id, ts, date, type, desc, amount }],
  fixed:    [{ id, name, amount, day, active, from (ciclo 'YYYY-MM' em que passa a valer) }],
  loans:    [{ id, name, bank, parcel, total (nº de parcelas), startKey ('YYYY-MM' do ciclo da 1ª parcela), day, inv? (id da fatura parcelada) }],
  reserve:  [{ id, ts, date, amount (negativo = retirada), note }],
  snaps:    [{ key, net, ativos, passivos }],
  paid:     { '<chave do item>': 'YYYY-MM-DD' },
  friends:  [{ id, name, tint }],
  debts:    [{ id, fid, dir ('owe' eu devo | 'owed' me devem), desc, amount, dates:['YYYY-MM-DD',...], src (id do gasto que originou o racha) }],
  parc:     { '<cartao>|<YYYY-MM>': { loanId, txId } }
}
```

Chaves de `paid`: `fixed:<id>:<ciclo>`, `loan:<id>:<ciclo>`, `inv:<cartao>|<YYYY-MM do vencimento>`, `fd:<dividaId>:<n da parcela>`. O valor é a data em que foi marcado como pago (não `true`).

## 6. Regras de negócio e cálculos

**Ciclo financeiro.** O mês do app começa no **dia do recebimento** (`settings.payday`), não no dia 1. A chave do ciclo é `YYYY-MM` do mês em que ele começa. `cycleRange(key)` dá início e fim (fim exclusivo). Se `payday = 1`, é o mês do calendário.

**Disponível do ciclo** (`summary(key).available`):

```
disponível = receitas do ciclo
           − gastos fixos ativos
           − parcelas de empréstimos ativas
           − faturas de cartão que vencem no ciclo (exceto as parceladas)
           − dívidas com amigos que vencem no ciclo (dir 'owe')
           − reserva (o maior entre a meta mensal e o que já foi guardado no ciclo)
           − gastos variáveis à vista (tudo que não é Crédito)
```

- **Receitas:** receitas lançadas no ciclo **+** (se ainda não houver receita do tipo "Salário" no ciclo e `salary > 0` e o ciclo for atual ou futuro) o **salário esperado** + o que amigos pagaram de volta (`owed` marcado como recebido dentro do ciclo).
- **Gasto fixo/empréstimo/fatura entram inteiros** desde o começo do ciclo, mesmo antes de pagar. **Marcar como pago é só controle** (checklist), não muda o disponível. Por isso **não se deve lançar um gasto fixo no "+"**: contaria duas vezes.

**Limite por dia** (ciclo atual):

```
dias restantes = dias até o fim do ciclo (mínimo 1)
base = disponível + gasto à vista de hoje
por dia = base > 0 ? base / dias restantes : 0
sobra hoje = por dia − gasto à vista de hoje
```

O rótulo muda para "Ainda pode gastar hoje" ou "passou do limite" conforme `sobra hoje >= 0`.

**Compras no crédito** (`installmentsOf`): **não reduzem o limite diário**; vão para faturas futuras.
- Primeiro vencimento (`firstDue`): se a compra é até o dia de fechamento do cartão, entra na fatura que fecha neste mês; depois, na seguinte. Se o vencimento é ≤ fechamento, a fatura vence no mês seguinte ao do fechamento.
- Parcelas iguais em centavos; a **última absorve a diferença** de arredondamento. `cur` permite lançar compra já parcelada (começa na parcela `cur`).
- Cada fatura agrupa itens por cartão e mês de vencimento; fatura "paga" = chave `inv:<cartao>|<YYYY-MM>` em `S.paid`.
- **Limite usado do cartão** = soma das faturas abertas (vencimento ≥ mês atual, não pagas, não parceladas). Livre = limite − usado. "Nas faturas seguintes" = soma das faturas abertas depois das duas primeiras.

**Saldo já comprometido** (`card.pre`): permite começar o app com valores certos nas próximas faturas sem criar compra falsa. `pre['YYYY-MM'] = valor` entra em `dv()` como item sintético ("Já comprometido (saldo inicial)", categoria Outros, `t.pre = true`). A lista no cartão começa na próxima fatura ainda por vencer.

**Parcelar fatura** (`saveParc`): o usuário informa entrada, nº de parcelas, valor de cada parcela, 1ª parcela (próximos 3 ciclos) e forma de pagamento da entrada. Efeito:
- a fatura original fica marcada em `S.parc[chave]` e **sai de todas as contas** (disponível, limite usado, patrimônio, categorias);
- a entrada vira um gasto à vista de hoje (cat "Outros", `parc: chave`);
- as parcelas viram um **empréstimo** (`Fatura <cartão> parcelada`) com `startKey` no ciclo escolhido;
- "Desfazer parcelamento" remove empréstimo, entrada e marca;
- a tela mostra financiado, total a pagar e custo extra (juros implícitos = parcelas×valor − (fatura − entrada)).
- **Limitação conhecida:** o limite do cartão é liberado na hora (no banco real só libera conforme paga). Ver BACKLOG.

**Empréstimos:** `loanInfo` — ativo quando `0 ≤ (ciclo − startKey) < total`; número da parcela = índice + 1. Avançam sozinhos a cada ciclo.

**Amigos e dívidas:** `owe` (eu devo) é saída no ciclo de cada data; `owed` (me devem) só vira entrada quando marcado como recebido. Dívidas podem ser parceladas (`dates[]`, parcelas iguais, última absorve centavos). **Racha de despesa:** ao salvar um gasto com amigos, `syncSplit` cria dívidas `owed` (uma por amigo, `src` = id do gasto); se o gasto foi no crédito, as datas acompanham os vencimentos das parcelas da fatura; o gasto continua inteiro no meu orçamento. Excluir/editar o gasto recria/remove as dívidas, preservando o que já foi marcado como recebido.

**Simulador de compra** (Planejar → Simular compra): valor, forma (à vista/crédito), nº de parcelas, cartão opcional; mostra quanto sobra por mês nos próximos ciclos. Sem cartão cadastrado usa fechamento 25/vencimento 5 (com aviso). Há botão "Limpar".

**Patrimônio** (`netWorth`): ativos = caixa (disponível + o que ainda não foi pago do ciclo) + reserva + investimentos + a receber de amigos; passivos = saldo de empréstimos + faturas futuras abertas + outras dívidas + a pagar a amigos. Líquido = ativos − passivos. "Salvar no histórico" grava um `snaps` do ciclo.

**Projeção** (12 ciclos): por ciclo, faturas + empréstimos + fixos + amigos, comparados à renda (salário cadastrado ou receitas do ciclo).

## 7. Design

- **Direção:** fintech premium, prioridade em funcionalidade, mobile primeiro. Inspirada em uma imagem de referência (app "auri") enviada pelo usuário: lima, lavanda, menta e pêssego sobre fundo neutro quente. O usuário aprovou ("amei tudo") e pediu só ajustes pontuais depois.
- **Fonte:** Inter (400–800), números tabulares (`font-feature-settings:"tnum"`), títulos em peso 800 com tracking negativo.
- **Tokens (tema claro):** fundo `#F2F1EC`, superfície `#FFFFFF`, superfície2 `#F6F5F1`, superfície3 `#ECEBE5`, texto `#111513`, texto2 `#38403C`, apagado `#6F7772`, **lima `#D8F46C`** (cor de ação; texto sobre ela `#1B2700`), lima-suave `#EEF9C4`, positivo `#1E8A4B`, negativo `#D2493A`, alerta `#BF8410`.
- **Tema escuro:** fundo `#0C0F0E`, superfície `#151917`, texto `#F1F4F0`, positivo `#5BD08A`, negativo `#FF7F6E`, alerta `#E8B04A`; no escuro o cartão destaque `.kp .dark` usa fundo lima com texto escuro.
- **Pastéis de categoria (claro):** lavanda `#DAD4FA`, menta `#CDEBDD`, pêssego `#F8D5C5`, céu `#D3E7F8`, rosa `#F8D0E1`, areia `#F0E4BE`, lima `#E5F5A8`, teal `#C6EAE9`, ameixa `#E5D0F2`, coral `#F9CFCB`, oliva `#DDE6BD`, cinza `#E3E5E1`.
- **Cores dos gráficos de fluxo:** amigos `#EE9DBF`, fixos `#A99BF0`, empréstimos `#F2A483`, cartão `#5FC79C`, reserva `#C6E84B`, variável `#7DB8EE`, livre = cor do texto.
- **Cores dos cartões:** ink `#1B211E`, lima `#C9EB4F`, lavanda `#BFB5F4`, menta `#9ED9BE`, pêssego `#F1AD8F`, céu `#93C4F0`.
- **Categorias padrão:** Moradia, Mercado, Transporte, Saúde, Educação, Lazer, Restaurantes, Assinaturas, Compras, Viagens, Imprevistos, Outros.
- **Componentes:** herói com número animado (o valor/dia) e anel; cartões `.kp` em grade; **folhas inferiores** (bottom sheets) para todo formulário; **barra de navegação em pílula flutuante** com 5 abas; **FAB "+" fixo** no canto inferior direito acima da barra (`right:18px; bottom:calc(100px + safe-area)`); chips para escolha (categoria, forma de pagamento, cartão); `.seg` (controle segmentado); toasts no **topo** (para não cobrir o FAB); linhas `.row` com checkbox `.ck` para contas a pagar; raio padrão 24px; sombras suaves.
- **Regras de layout aprendidas:** `grid-template-columns:minmax(0,1fr)` e `min-width:0` nas colunas (evita estouro horizontal no celular); rótulo da aba "Extrato" (nome longo estourava a barra); texto central da rosca com 18px.
- **Login:** tela cheia `#auth` sobre o app, mesma linguagem visual (logo "P" em lima sobre fundo escuro, campos `.inp`, botão lima).

## 8. Decisões e o porquê (incluindo o que foi descartado)

- **Arquivo único + vanilla JS** (igual ao app de treino): publicação trivial no GitHub Pages e o usuário só precisa manter o nome `index.html`.
- **Sem bibliotecas de gráfico:** SVG manual, para zero dependências.
- **Dados em `localStorage` primeiro**, depois nuvem: o usuário queria usar em vários celulares sem perder nada. Antes disso, o aviso padrão era "dados ficam só neste aparelho; use Exportar backup".
- **Criar o repositório:** a API/`gh` falhou (HTTP 403 / token inválido) → o repositório foi criado pelo navegador do usuário (Claude in Chrome) e o push foi feito por git depois de anexar o repo à sessão. O Pages foi ligado pela interface web.
- **Não virou "artefato" do Claude:** o app mora no GitHub Pages. Um artefato teria outra origem e começaria sem os dados (o armazenamento é por endereço). Decidido manter só o link do GitHub.
- **Banco genérico (`kind` + `data jsonb`) em vez de uma tabela por tipo:** qualquer dado existente cabe sem migração de esquema, e os cálculos continuam idênticos. Custo: não dá para consultar campos direto no SQL. Se um dia precisar, normalizar é uma migração futura.
- **Soft delete (`deleted`)** para a exclusão chegar a todos os celulares.
- **Conflito por registro, "o mais recente vence"** (não por campo). `settings` é um registro só.
- **Registros antigos sem data de edição = os mais antigos** (`updated_at = 1ms`): na migração, nunca sobrescrevem algo já na nuvem. Se o mesmo id existir em dois celulares com valores diferentes e sem data, vale o que já está na nuvem.
- **Admin por tabela (`app_admins`)**, nunca por flag no navegador; admin **não lê dados financeiros** de outros usuários por padrão.
- **Projeto Supabase separado do app de treino:** a primeira versão compartilhava o projeto (decisão original do pedido, com prefixo `gastos_` nas tabelas). Em produção isso misturou contas e redefinição de senha; foi separado em um projeto próprio.
- **`storageKey` própria (`sb-prumo-auth`)** para a sessão não colidir com outro app na mesma origem (`darlonlael123.github.io`).
- **Cópia de teste em `/teste/`:** foi usada para o usuário validar login e migração sem tocar no app principal; depois que ele aprovou, o `index.html` principal foi trocado e a pasta removida.
- **Demo/"dados de exemplo" removidos** depois do login (jogariam dados falsos na conta real).
- **Parcelar fatura reaproveita o módulo de empréstimos** (em vez de criar um novo tipo de dívida): menos código, e as parcelas já entram em disponível, projeção e patrimônio.
- **Saldo já comprometido (`card.pre`)** em vez de "gasto falso": o usuário disse que não queria registrar R$ 500 de compra só para preencher a fatura.
- **Parcelas futuras → "Nas faturas seguintes":** o rótulo antigo ("Parcelas futuras") confundiu o usuário (achou que era o parcelamento de fatura).
- **Testes:** Playwright em Chrome headless (Python) + um Supabase simulado para testar a sincronização com dois "celulares"; o SQL foi testado em um Postgres 16 real (RLS, conflito, admin).

## 9. Preferências do usuário

- Idioma: **português do Brasil**, tom simples e direto, explicações curtas e em passos.
- Mantém o nome **`index.html`** (já dito sobre o app de treino e o Prumo).
- **Publicação no GitHub:**
  - Em 08/12 pediu: "sempre que fizermos atualizações no app, você atualiza o arquivo no GitHub" (publicar após cada atualização combinada).
  - Para a mudança grande de login/banco pediu o contrário: mostrar resumo e como testar, **e só atualizar depois que ele testar e aprovar**.
  - Regra prática: pequenas melhorias combinadas na conversa → publicar e avisar; mudanças de login, banco, migração de dados ou que apaguem/alterem dados → **esperar aprovação**. Em dúvida, perguntar. **A CONFIRMAR** se ele quer manter essa distinção.
- Quer **cuidado com os dados**: nada de apagar dados locais sem confirmação; backup antes de mudanças de armazenamento.
- Prefere que o Claude **faça os passos no navegador dele** (GitHub, painel do Supabase) quando possível; **senhas ele mesmo digita**.
- Dá feedback por prints de tela do celular (iPhone/Safari). Testar sempre em viewport de celular (≈ 414 px de largura).
- Quer o design bonito e premium, mas "priorizando funcionalidade".

## 10. Problemas conhecidos e pontos em aberto

1. **Limite do cartão libera ao parcelar a fatura** (no banco real fica ocupado até pagar). Ofereci ajustar; **sem resposta** do usuário.
2. **Registros sem data de edição** (dados antigos migrados) perdem para a nuvem em caso de conflito. Aceito, documentado.
3. **`legacyRead` oferece dados de `prumo.u.<outro usuário>` do mesmo aparelho.** Em celular compartilhado por duas contas, uma pode ser convidada a importar dados da outra. Revisar (restringir ao caso de troca de projeto Supabase ou pedir confirmação explícita). **A CONFIRMAR** o impacto.
4. **Primeira abertura precisa de internet** (biblioteca do Supabase vem de CDN). Depois de logado abre offline, mas não há service worker/manifest.
5. **Cache de versão antiga no celular** (sem service worker): depende de recarregar. Mitigação: linha de versão em Ajustes.
6. **O app renderiza por trás da tela de login** (vazio) antes da autenticação. Sem efeito visível; só desperdício.
7. **Admin só lista usuários**; remover usuário exige o painel do Supabase.
8. **Tema e "ocultar valores" sincronizam** entre aparelhos (pode não ser o desejado).
9. **Sincronização por polling** (45 s + eventos); não há realtime.
10. **Painel do Supabase quebra com tradução automática do Chrome** ("Failed to execute removeChild"). Desative a tradução nessa página.
11. **Estado do projeto novo não verificado nesta conversa** (SQL rodado pelo usuário): ver 4.5/seção 4.
12. Objetos do Prumo ficaram no **projeto antigo** compartilhado com o treino (ver seção 4, "Sobras").
13. Nenhum bug de cálculo em aberto conhecido. O último relato do usuário ("acho que algo deu errado", 14/12) foi esclarecido pela nota dele: o link de redefinição caía no app de treino (causa: Site URL/projeto compartilhado). **A CONFIRMAR** que não sobrou outro problema.

### 4.5 Consulta de verificação do banco (somente leitura)

```sql
select
 (select count(*) from information_schema.tables where table_schema='public' and table_name in ('profiles','app_admins','gastos_registros')) as tabelas,        -- esperado 3
 (select count(*) from pg_policies where tablename in ('profiles','app_admins','gastos_registros')) as policies,                                                  -- esperado >= 6
 (select count(*) from pg_proc where proname in ('gastos_sync_upsert','is_app_admin','handle_new_user_profile','gastos_set_synced_at')) as funcoes,                -- esperado 4
 (select count(*) from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relname in ('profiles','app_admins','gastos_registros') and c.relrowsecurity) as tabelas_com_rls; -- esperado 3
```

## 11. Como testar

- Os testes (em `tests/`) usam **Playwright + Chrome headless** abrindo o `index.html` por `file://` e a ponte `window.__prumo`. `t1..t10` cobrem demo, gasto à vista e no crédito, simulador, amigos/racha, estouro de layout, saldo comprometido e parcelar fatura. `t11.py` + `mock_sb.js` simulam o Supabase em memória e testam dois celulares (migração sem duplicar, edição/exclusão entre aparelhos, offline, conflito, admin, sair). Ajuste os caminhos (`/home/claude/...`, `/usr/bin/google-chrome`) ao seu ambiente.
- **Dados de exemplo:** `demoData()` (global) gera 3 cartões, fixos, empréstimos e amigos. Números de referência desse conjunto (hoje 2026-12): disponível 224,61; por dia 11,28; faturas 1154,06; fixos 1054,80; empréstimos 321,68; amigos 60; renda 3200. Se mudar cálculo, esses números devem se manter (variam com a data de hoje).
- **Teste manual obrigatório depois de mexer em login/sincronização:** criar conta, entrar, enviar dados antigos, editar em um celular e ver no outro, ficar offline e voltar.
- Verifique sempre `node -e` / console sem erros (`pageerror`) depois de editar o `<script>`.
- O Chrome do ambiente de IA não alcança o Supabase real; para testar a sincronização lá, use o mock.

## 12. A CONFIRMAR (resumo)

- Estado atual do projeto `prumo` no Supabase (tabelas, policies, Redirect URLs, "Confirm email").
- Se a distinção "pequenas mudanças publicam direto / mudanças de dados esperam aprovação" é a regra permanente.
- Se o limite do cartão deve continuar ocupado ao parcelar a fatura.
- Se deve haver limpeza do projeto antigo (`meus-apps`) e como isso afeta o app de treino.
- Datas exatas de cada versão (o histórico usa as datas da conversa: 08/12 e 14/12/2026).
