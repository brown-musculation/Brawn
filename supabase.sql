-- Brawn : schéma Supabase.
-- À exécuter une seule fois : Supabase > SQL Editor > New query > coller > Run.

-- 1. Profils (un par compte Supabase Auth)
create table if not exists public.profiles (
  id         uuid primary key references auth.users(id) on delete cascade,
  username   text unique not null,
  first      text not null default '',
  last       text not null default '',
  birth      date,
  email      text,
  country    text not null default '',
  role       text not null default 'user' check (role in ('user','admin')),
  created_at timestamptz not null default now()
);

-- 2. Documents (séances, poids, photos, signalements), un document JSON par ligne
create table if not exists public.docs (
  path       text primary key,
  owner      uuid not null default auth.uid() references auth.users(id) on delete cascade,
  data       jsonb not null,
  updated_at timestamptz not null default now(),
  constraint docs_size check (octet_length(data::text) < 3000000),
  constraint docs_path check (path ~ '^(d|reports)/[A-Za-z0-9._/-]+$')
);

-- 3. Fonctions d'aide
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin')
$$;

create or replace function public.my_username() returns text
language sql stable security definer set search_path = public as $$
  select username from public.profiles where id = auth.uid()
$$;

create or replace function public.username_free(u text) returns boolean
language sql stable security definer set search_path = public as $$
  select not exists (select 1 from public.profiles where username = lower(u)) and lower(u) <> 'admin'
$$;
grant execute on function public.username_free(text) to anon, authenticated;

-- 4. Création automatique du profil à l'inscription
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  m    jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  base text;
  cand text;
  n    int := 0;
  bd   date;
begin
  base := lower(regexp_replace(coalesce(m->>'username', split_part(new.email, '@', 1)), '[^a-z0-9._-]', '', 'g'));
  if length(base) < 3 then base := 'user' || substr(md5(new.id::text), 1, 6); end if;
  base := left(base, 26);
  cand := base;
  while exists (select 1 from public.profiles where username = cand) or cand = 'admin' loop
    n := n + 1;
    cand := base || n::text;
  end loop;
  begin
    bd := (m->>'birth')::date;
  exception when others then
    bd := null;
  end;
  insert into public.profiles (id, username, first, last, birth, email, country)
  values (new.id, cand, left(coalesce(m->>'first', ''), 40), left(coalesce(m->>'last', ''), 40),
          bd, new.email, left(coalesce(m->>'country', ''), 2));
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- 5. Suppression d'un compte par l'administrateur
create or replace function public.admin_delete_user(u text) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  select id into uid from public.profiles where username = u and role = 'user';
  if uid is null then return; end if;
  delete from auth.users where id = uid;   -- supprime aussi le profil et les documents (cascade)
end $$;
revoke all on function public.admin_delete_user(text) from public, anon;
grant execute on function public.admin_delete_user(text) to authenticated;

-- 5 bis. Suppression de son propre compte (identique à supabase-compte.sql)
create or replace function public.delete_my_account(confirm boolean default false) returns text
language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid();
begin
  if uid is null then raise exception 'not allowed'; end if;
  if not exists (select 1 from public.profiles where id = uid and role = 'user') then
    raise exception 'not allowed';   -- un administrateur ne peut pas se supprimer ici
  end if;
  if confirm is not true then return 'ready'; end if;   -- simple vérification, rien n'est supprimé
  delete from auth.users where id = uid;   -- supprime aussi le profil et les documents (cascade)
  return 'deleted';
end $$;
revoke all on function public.delete_my_account(boolean) from public, anon;
grant execute on function public.delete_my_account(boolean) to authenticated;

-- 6. Règles d'accès (Row Level Security)
alter table public.profiles enable row level security;
alter table public.docs     enable row level security;

drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_admin());
-- aucune règle d'écriture sur profiles : personne ne peut changer son rôle depuis l'application

drop policy if exists docs_select on public.docs;
create policy docs_select on public.docs for select to authenticated
  using (
    public.is_admin()
    or (split_part(path, '/', 1) = 'd' and split_part(path, '/', 2) = public.my_username())
    or (split_part(path, '/', 1) = 'reports' and owner = auth.uid())
  );

drop policy if exists docs_insert on public.docs;
create policy docs_insert on public.docs for insert to authenticated
  with check (
    owner = auth.uid()
    and (
      (split_part(path, '/', 1) = 'd' and split_part(path, '/', 2) = public.my_username())
      or split_part(path, '/', 1) = 'reports'
    )
  );

drop policy if exists docs_update on public.docs;
create policy docs_update on public.docs for update to authenticated
  using (
    (split_part(path, '/', 1) = 'd' and split_part(path, '/', 2) = public.my_username())
    or (split_part(path, '/', 1) = 'reports' and (owner = auth.uid() or public.is_admin()))
  )
  with check (
    (split_part(path, '/', 1) = 'd' and split_part(path, '/', 2) = public.my_username() and owner = auth.uid())
    or (split_part(path, '/', 1) = 'reports' and (owner = auth.uid() or public.is_admin()))
  );

drop policy if exists docs_delete on public.docs;
create policy docs_delete on public.docs for delete to authenticated
  using (
    (split_part(path, '/', 1) = 'd' and split_part(path, '/', 2) = public.my_username())
    or (public.is_admin() and split_part(path, '/', 1) in ('d', 'reports'))
  );

-- 7. Synchronisation en direct
do $$ begin
  begin alter publication supabase_realtime add table public.docs;     exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.profiles; exception when duplicate_object then null; end;
end $$;

-- 8. Compte administrateur
-- Crée d'abord ton compte dans l'application avec ton adresse e-mail,
-- puis remplace l'adresse ci-dessous et exécute cette ligne seule :
-- update public.profiles set role = 'admin' where email = 'TON_ADRESSE@exemple.ch';

-- 9. Photos : voir aussi supabase-photos.sql (Storage et plafond de 30 photos par compte).
-- Exécute ce second fichier après celui-ci.
