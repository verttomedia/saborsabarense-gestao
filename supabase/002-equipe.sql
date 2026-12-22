-- Hub Sabor Sabarense · atualização 2: perfis (acesso restrito das gerentes),
-- relatos da equipe e arquivos (fotos, vídeos e áudios).
-- Cole tudo no Supabase: SQL Editor > New query > Run. Pode rodar de novo sem problema.

-- 1. Nova coleção "relato" (relatos de clientes e ocorrências que as gerentes registram)
alter table public.docs drop constraint if exists docs_col_ok;
alter table public.docs add constraint docs_col_ok check (col in
  ('lanc','aval','post','mural','acao','evento','snap','meta','relatorio','execucao','relato'));

-- 2. Perfis: quem é administrador (proprietários e Vertto) e quem é gerente.
--    Quem não tiver perfil é tratado como gerente (acesso mínimo).
create table if not exists public.perfis (
  user_id   uuid primary key references auth.users(id) on delete cascade,
  nome      text,
  papel     text not null default 'gerente' check (papel in ('admin','gerente')),
  criado_em timestamptz not null default now()
);
alter table public.perfis enable row level security;

create or replace function public.meu_papel() returns text
language sql stable security definer set search_path = public as $$
  select coalesce((select papel from public.perfis where user_id = auth.uid()), 'gerente');
$$;
revoke all on function public.meu_papel() from public, anon;
grant execute on function public.meu_papel() to authenticated;

drop policy if exists perfis_ler on public.perfis;
create policy perfis_ler on public.perfis for select to authenticated using (true);
revoke all on public.perfis from anon;
grant select on public.perfis to authenticated;
grant all on public.perfis to service_role;

-- 3. Regras de acesso aos registros
--    Administradores: tudo. Gerentes: só lançamentos do dia, relatos e a configuração (para ver pratos e preços).
drop policy if exists docs_select on public.docs;
drop policy if exists docs_insert on public.docs;
drop policy if exists docs_update on public.docs;
drop policy if exists docs_delete on public.docs;
create policy docs_select on public.docs for select to authenticated using (
  public.meu_papel() = 'admin' or col in ('lanc','relato') or (col = 'meta' and id = 'config'));
create policy docs_insert on public.docs for insert to authenticated with check (
  public.meu_papel() = 'admin' or col in ('lanc','relato'));
create policy docs_update on public.docs for update to authenticated
  using (public.meu_papel() = 'admin' or col in ('lanc','relato'))
  with check (public.meu_papel() = 'admin' or col in ('lanc','relato'));
create policy docs_delete on public.docs for delete to authenticated using (public.meu_papel() = 'admin');

-- 4. Arquivos (fotos e vídeos dos posts, áudios e fotos dos relatos). Privado: só com login.
insert into storage.buckets (id, name, public, file_size_limit)
values ('arquivos', 'arquivos', false, 52428800)
on conflict (id) do update set public = false, file_size_limit = 52428800;

drop policy if exists arquivos_ler on storage.objects;
drop policy if exists arquivos_enviar on storage.objects;
drop policy if exists arquivos_apagar on storage.objects;
create policy arquivos_ler on storage.objects for select to authenticated using (
  bucket_id = 'arquivos' and (public.meu_papel() = 'admin' or name like 'relatos/%'));
create policy arquivos_enviar on storage.objects for insert to authenticated with check (
  bucket_id = 'arquivos' and (public.meu_papel() = 'admin' or name like 'relatos/%'));
create policy arquivos_apagar on storage.objects for delete to authenticated using (
  bucket_id = 'arquivos' and public.meu_papel() = 'admin');
