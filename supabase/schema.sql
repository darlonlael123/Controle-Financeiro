-- =====================================================================
-- APP GASTOS (Prumo) — script único para o Editor SQL do Supabase
-- Pode ser rodado mais de uma vez sem erro.
-- Tabelas deste app têm o prefixo "gastos_". As tabelas compartilhadas
-- com o app de treino (profiles, app_admins) só são criadas se não existirem.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1) TABELAS COMPARTILHADAS (profiles e app_admins)
-- ---------------------------------------------------------------------
create table if not exists public.profiles (
  id         uuid primary key references auth.users (id) on delete cascade,
  email      text,
  created_at timestamptz not null default now()
);
-- caso a tabela já exista (criada pelo outro app) com menos colunas:
alter table public.profiles add column if not exists email text;
alter table public.profiles add column if not exists created_at timestamptz not null default now();

create table if not exists public.app_admins (
  user_id uuid primary key references auth.users (id) on delete cascade
);

alter table public.profiles   enable row level security;
alter table public.app_admins enable row level security;

-- Função que diz se quem está logado é admin (lê app_admins sem depender de RLS)
create or replace function public.is_app_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.app_admins a where a.user_id = auth.uid());
$$;
revoke all on function public.is_app_admin() from public;
grant execute on function public.is_app_admin() to authenticated;

-- profiles: cada um vê o próprio perfil; o admin vê a lista de todos (somente leitura)
drop policy if exists profiles_select_own_or_admin on public.profiles;
create policy profiles_select_own_or_admin on public.profiles
  for select to authenticated
  using (id = auth.uid() or public.is_app_admin());

-- app_admins: cada usuário só enxerga a própria linha (serve para saber se é admin).
-- Ninguém altera esta tabela pelo app: só você, pelo Editor SQL.
drop policy if exists app_admins_select_own on public.app_admins;
create policy app_admins_select_own on public.app_admins
  for select to authenticated
  using (user_id = auth.uid());

-- Trigger: cria o profile automaticamente quando alguém se cadastra
create or replace function public.handle_new_user_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, email, created_at)
  values (new.id, new.email, coalesce(new.created_at, now()))
  on conflict (id) do nothing;
  return new;
end;
$$;

-- só cria o trigger se ainda não existir um trigger de profiles em auth.users
-- (o app de treino pode já ter criado o dele)
do $$
begin
  if not exists (
    select 1 from pg_trigger t
    where t.tgrelid = 'auth.users'::regclass
      and not t.tgisinternal
      and t.tgname ilike '%profile%'
  ) then
    create trigger on_auth_user_created_profile
      after insert on auth.users
      for each row execute function public.handle_new_user_profile();
  end if;
end $$;

-- Preenche profiles para quem já tinha cadastro antes deste script
insert into public.profiles (id, email, created_at)
select u.id, u.email, u.created_at from auth.users u
on conflict (id) do nothing;

-- ---------------------------------------------------------------------
-- 2) TABELA DESTE APP: gastos_registros
--    Um registro = uma linha (lançamento, cartão, gasto fixo, empréstimo,
--    amigo, dívida, reserva, configuração, etc.). "kind" diz o tipo e
--    "data" guarda o conteúdo exatamente como o app usa.
-- ---------------------------------------------------------------------
create table if not exists public.gastos_registros (
  user_id    uuid        not null default auth.uid() references auth.users (id) on delete cascade,
  kind       text        not null,
  id         text        not null,
  data       jsonb       not null default '{}'::jsonb,
  deleted    boolean     not null default false,
  updated_at timestamptz not null default now(),   -- quando o registro foi alterado (relógio do aparelho)
  synced_at  timestamptz not null default clock_timestamp(),  -- quando chegou ao servidor
  primary key (user_id, kind, id)
);
create index if not exists gastos_registros_user_synced_idx on public.gastos_registros (user_id, synced_at);

-- marca o horário em que o servidor recebeu a alteração
create or replace function public.gastos_set_synced_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.synced_at := clock_timestamp();
  return new;
end;
$$;
drop trigger if exists gastos_registros_synced_at on public.gastos_registros;
create trigger gastos_registros_synced_at
  before insert or update on public.gastos_registros
  for each row execute function public.gastos_set_synced_at();

-- Segurança: cada usuário lê/insere/altera/apaga SOMENTE as próprias linhas
alter table public.gastos_registros enable row level security;

drop policy if exists gastos_registros_select on public.gastos_registros;
create policy gastos_registros_select on public.gastos_registros
  for select to authenticated using (user_id = auth.uid());

drop policy if exists gastos_registros_insert on public.gastos_registros;
create policy gastos_registros_insert on public.gastos_registros
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists gastos_registros_update on public.gastos_registros;
create policy gastos_registros_update on public.gastos_registros
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists gastos_registros_delete on public.gastos_registros;
create policy gastos_registros_delete on public.gastos_registros
  for delete to authenticated using (user_id = auth.uid());

-- Função de sincronização: grava vários registros de uma vez e,
-- em caso de conflito, mantém o MAIS RECENTE (updated_at). Roda com as
-- permissões de quem chamou, então a RLS continua valendo.
create or replace function public.gastos_sync_upsert(rows jsonb)
returns integer
language plpgsql
security invoker
set search_path = public
as $$
declare
  n integer;
begin
  insert into public.gastos_registros (user_id, kind, id, data, deleted, updated_at)
  select auth.uid(),
         r->>'kind',
         r->>'id',
         coalesce(r->'data', '{}'::jsonb),
         coalesce((r->>'deleted')::boolean, false),
         least((r->>'updated_at')::timestamptz, now() + interval '5 minutes')
  from jsonb_array_elements(rows) as r
  on conflict (user_id, kind, id) do update
    set data       = excluded.data,
        deleted    = excluded.deleted,
        updated_at = excluded.updated_at
    where public.gastos_registros.updated_at < excluded.updated_at;
  get diagnostics n = row_count;
  return n;
end;
$$;
revoke all on function public.gastos_sync_upsert(jsonb) from public;
grant execute on function public.gastos_sync_upsert(jsonb) to authenticated;

-- ---------------------------------------------------------------------
-- 3) VIRAR ADMIN  (rode SOMENTE depois de criar a sua conta no app)
--    E-mail do dono: SEU_EMAIL_AQUI@exemplo.com (precisa ser o mesmo do cadastro no app).
-- ---------------------------------------------------------------------
insert into public.app_admins (user_id)
select id from auth.users where lower(email) = lower('SEU_EMAIL_AQUI@exemplo.com')
on conflict (user_id) do nothing;
