# Backlog do Prumo

Ordem de prioridade proposta. Itens marcados **(sugestão)** foram ideias minhas durante a conversa e **não** foram pedidas pelo usuário; confirme antes de fazer. Nenhum item pedido pelo usuário ficou pendente.

## Alta
1. **Conferir o banco do projeto `prumo`** (A CONFIRMAR): rodar a consulta de verificação (CLAUDE.md, 4.5) e comparar com `supabase/schema.sql`; conferir *Confirm email* e Redirect URLs.
2. **Revisar `legacyRead` em celular compartilhado** (sugestão): hoje oferece dados de qualquer `prumo.u.*` do aparelho; deve pedir confirmação clara ou restringir ao caso de troca de projeto.
3. **Lembrete de backup** (sugestão): aviso no app para exportar um backup de vez em quando (a nuvem não faz versões).

## Média
4. **Limite do cartão ao parcelar fatura** (sugestão): hoje o limite é liberado na hora; opção de manter ocupado até pagar as parcelas. Já oferecido ao usuário, sem resposta.
5. **Limpar o projeto antigo `meus-apps`** (sugestão): objetos `gastos_*` sobrando (tabela vazia e funções). Só após conferir o que o app de treino usa (`profiles`, `app_admins`, `is_app_admin`, trigger).
6. **Funcionar offline desde a primeira abertura** (sugestão): service worker + manifest PWA, e trazer a biblioteca do Supabase para o próprio repositório em vez do CDN. Resolve também o cache de versão antiga.
7. **Não sincronizar tema e "ocultar valores" entre aparelhos** (sugestão), se o usuário preferir configuração por celular.
8. **Não renderizar o app por trás do login** (otimização pequena).

## Baixa
9. **Sincronização em tempo real** (sugestão): usar Realtime do Supabase em vez de checar a cada 45 s.
10. **Tabelas normalizadas** (sugestão) se algum dia precisar consultar dados por SQL (hoje tudo é `jsonb` em `gastos_registros`).
11. **Remover usuários pelo painel admin** do app: exigiria função segura no servidor; **não** usar `service_role` no navegador.
12. **Pasta `tests/` no repositório** com os scripts Playwright e o mock do Supabase usados nesta conversa (hoje só existem no ambiente da conversa; foram descritos em CLAUDE.md, seção 11).
13. **Explicação de erros de rede/e-mail** mais amigáveis (limite de envios do e-mail padrão do Supabase). Para volume maior: SMTP próprio.
