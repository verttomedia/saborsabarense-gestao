-- Hub Sabor Sabarense · banco de dados (Supabase, plano gratuito)
-- Cole tudo no Supabase: SQL Editor > New query > Run. Pode rodar de novo sem problema.

-- 1. Tabela única de documentos: cada linha é um registro do Hub
--    (col = coleção: lanc, aval, post, mural, acao, evento, snap, meta, relatorio, execucao)
create table if not exists public.docs (
  col        text        not null,
  id         text        not null,
  data       jsonb       not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  updated_by uuid        default auth.uid(),
  primary key (col, id),
  constraint docs_col_ok check (col in ('lanc','aval','post','mural','acao','evento','snap','meta','relatorio','execucao'))
);

create or replace function public.docs_touch() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  new.updated_by := coalesce(auth.uid(), new.updated_by);
  return new;
end $$;

drop trigger if exists docs_touch on public.docs;
create trigger docs_touch before insert or update on public.docs
for each row execute function public.docs_touch();

-- 2. Segurança: só quem tem login (convidado pelo painel do Supabase) lê e escreve.
--    Visitantes sem login não veem nada.
alter table public.docs enable row level security;

drop policy if exists docs_select on public.docs;
drop policy if exists docs_insert on public.docs;
drop policy if exists docs_update on public.docs;
drop policy if exists docs_delete on public.docs;
create policy docs_select on public.docs for select to authenticated using (true);
create policy docs_insert on public.docs for insert to authenticated with check (true);
create policy docs_update on public.docs for update to authenticated using (true) with check (true);
create policy docs_delete on public.docs for delete to authenticated using (true);

revoke all on public.docs from anon;
grant select, insert, update, delete on public.docs to authenticated;

-- 3. Atualização parcial (o site usa para mudar um campo sem apagar os outros)
create or replace function public.doc_patch(p_col text, p_id text, p_patch jsonb)
returns void
language sql
security invoker
as $$
  insert into public.docs (col, id, data) values (p_col, p_id, p_patch)
  on conflict (col, id) do update set data = public.docs.data || excluded.data;
$$;

-- 4. Mescla profunda (o robô usa para somar dados de várias fontes no mesmo registro)
create or replace function public.jsonb_deep_merge(a jsonb, b jsonb)
returns jsonb
language sql
immutable
as $$
  select case
    when jsonb_typeof(a) = 'object' and jsonb_typeof(b) = 'object' then
      (select coalesce(jsonb_object_agg(k,
         case when a ? k and b ? k then public.jsonb_deep_merge(a -> k, b -> k)
              when b ? k then b -> k
              else a -> k end), '{}'::jsonb)
       from (select jsonb_object_keys(a) as k union select jsonb_object_keys(b)) keys)
    else b
  end;
$$;

create or replace function public.doc_merge(p_col text, p_id text, p_data jsonb)
returns void
language sql
security invoker
as $$
  insert into public.docs (col, id, data) values (p_col, p_id, p_data)
  on conflict (col, id) do update set data = public.jsonb_deep_merge(public.docs.data, excluded.data);
$$;

revoke all on function public.doc_patch(text, text, jsonb) from public, anon;
revoke all on function public.doc_merge(text, text, jsonb) from public, anon;
grant execute on function public.doc_patch(text, text, jsonb) to authenticated;
grant execute on function public.doc_merge(text, text, jsonb) to authenticated;
grant execute on function public.doc_patch(text, text, jsonb) to service_role;
grant execute on function public.doc_merge(text, text, jsonb) to service_role;
grant select, insert, update, delete on public.docs to service_role;

-- 5. Tempo real: o site atualiza sozinho quando alguém (ou o robô) salva algo
do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'docs') then
    alter publication supabase_realtime add table public.docs;
  end if;
end $$;
