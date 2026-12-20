-- WOKE: tabela de sincronização. Cole tudo no Supabase > SQL Editor > Run.
create table if not exists public.woke_sync (
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  key        text not null,
  data       jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, key)
);

alter table public.woke_sync enable row level security;

drop policy if exists "woke_select" on public.woke_sync;
drop policy if exists "woke_insert" on public.woke_sync;
drop policy if exists "woke_update" on public.woke_sync;
drop policy if exists "woke_delete" on public.woke_sync;
create policy "woke_select" on public.woke_sync for select to authenticated using (user_id = auth.uid());
create policy "woke_insert" on public.woke_sync for insert to authenticated with check (user_id = auth.uid());
create policy "woke_update" on public.woke_sync for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "woke_delete" on public.woke_sync for delete to authenticated using (user_id = auth.uid());

grant select, insert, update, delete on public.woke_sync to authenticated;

create or replace function public.woke_touch() returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end $$;
drop trigger if exists woke_touch on public.woke_sync;
create trigger woke_touch before update on public.woke_sync for each row execute function public.woke_touch();

-- ===== Imagens e GIFs dos meses (Supabase Storage) =====
-- Bucket privado "woke-media": cada usuário só enxerga a própria pasta (<id do usuário>/<AAAA-MM>).
-- Limite de 6 MiB por arquivo (o app aceita GIF de até 5 MB).
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('woke-media', 'woke-media', false, 6291456, array['image/jpeg','image/png','image/webp','image/gif'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "woke_media_select" on storage.objects;
drop policy if exists "woke_media_insert" on storage.objects;
drop policy if exists "woke_media_update" on storage.objects;
drop policy if exists "woke_media_delete" on storage.objects;
create policy "woke_media_select" on storage.objects for select to authenticated
  using (bucket_id = 'woke-media' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "woke_media_insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'woke-media' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "woke_media_update" on storage.objects for update to authenticated
  using (bucket_id = 'woke-media' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'woke-media' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "woke_media_delete" on storage.objects for delete to authenticated
  using (bucket_id = 'woke-media' and (storage.foldername(name))[1] = auth.uid()::text);

-- ===== Cápsula do tempo =====
-- A abertura é liberada pelo SERVIDOR (relógio do Supabase): antes da data, o texto e os arquivos não podem ser lidos
-- pelo app nem pela API da conta, e a cápsula não pode ser alterada nem cancelada. (Quem tem acesso ao painel do projeto,
-- como você, ainda enxerga as tabelas; a trava vale contra o app e contra mudar a hora do aparelho.)
create table if not exists public.woke_capsules (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title      text not null check (char_length(title) between 1 and 80),
  open_at    timestamptz not null,
  created_at timestamptz not null default now(),
  n_files    int not null default 0,
  has_text   boolean not null default false
);
create table if not exists public.woke_capsule_content (
  capsule_id uuid primary key references public.woke_capsules(id) on delete cascade,
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  body       text not null default '' check (char_length(body) <= 20000),
  files      jsonb not null default '[]'::jsonb
);
alter table public.woke_capsules enable row level security;
alter table public.woke_capsule_content enable row level security;

drop policy if exists "cap_select" on public.woke_capsules;
drop policy if exists "cap_insert" on public.woke_capsules;
drop policy if exists "cap_delete" on public.woke_capsules;
create policy "cap_select" on public.woke_capsules for select to authenticated using (user_id = auth.uid());
create policy "cap_insert" on public.woke_capsules for insert to authenticated with check (user_id = auth.uid() and open_at > now());
-- só dá para apagar depois que a cápsula já pode ser aberta; não existe update (não dá para antecipar a data)
create policy "cap_delete" on public.woke_capsules for delete to authenticated using (user_id = auth.uid() and open_at <= now());

drop policy if exists "capc_select" on public.woke_capsule_content;
drop policy if exists "capc_insert" on public.woke_capsule_content;
create policy "capc_select" on public.woke_capsule_content for select to authenticated
  using (user_id = auth.uid() and exists (select 1 from public.woke_capsules c where c.id = capsule_id and c.user_id = auth.uid() and c.open_at <= now()));
create policy "capc_insert" on public.woke_capsule_content for insert to authenticated
  with check (user_id = auth.uid() and exists (select 1 from public.woke_capsules c where c.id = capsule_id and c.user_id = auth.uid() and c.open_at > now()));

grant select, insert, delete on public.woke_capsules to authenticated;
grant select, insert on public.woke_capsule_content to authenticated;

create or replace function public.woke_now() returns timestamptz language sql stable as $$ select now() $$;
grant execute on function public.woke_now() to authenticated;

-- cria a cápsula e o conteúdo na mesma transação
create or replace function public.woke_capsule_create(p_id uuid, p_title text, p_open_at timestamptz, p_body text, p_files jsonb)
returns uuid language plpgsql security invoker set search_path = public as $$
declare nf int := jsonb_array_length(coalesce(p_files, '[]'::jsonb));
begin
  if auth.uid() is null then raise exception 'Entre na sua conta.'; end if;
  if p_open_at <= now() + interval '30 seconds' then raise exception 'A data de abertura precisa estar no futuro.'; end if;
  if coalesce(trim(p_body), '') = '' and nf = 0 then raise exception 'A cápsula está vazia.'; end if;
  if nf > 5 then raise exception 'No máximo 5 arquivos por cápsula.'; end if;
  insert into public.woke_capsules (id, title, open_at, n_files, has_text)
    values (p_id, trim(p_title), p_open_at, nf, coalesce(trim(p_body), '') <> '');
  insert into public.woke_capsule_content (capsule_id, body, files)
    values (p_id, coalesce(p_body, ''), coalesce(p_files, '[]'::jsonb));
  return p_id;
end $$;
grant execute on function public.woke_capsule_create(uuid, text, timestamptz, text, jsonb) to authenticated;

-- arquivos da cápsula (bucket privado, até 10 MiB cada: PDF e imagens)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('woke-capsules', 'woke-capsules', false, 10485760, array['image/jpeg','image/png','image/webp','image/gif','application/pdf'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "woke_caps_select" on storage.objects;
drop policy if exists "woke_caps_insert" on storage.objects;
drop policy if exists "woke_caps_delete" on storage.objects;
-- ler: só depois da data de abertura
create policy "woke_caps_select" on storage.objects for select to authenticated
  using (bucket_id = 'woke-capsules' and (storage.foldername(name))[1] = auth.uid()::text
    and exists (select 1 from public.woke_capsules c where c.id::text = (storage.foldername(name))[2] and c.user_id = auth.uid() and c.open_at <= now()));
create policy "woke_caps_insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'woke-capsules' and (storage.foldername(name))[1] = auth.uid()::text);
-- apagar: não enquanto a cápsula estiver lacrada (só arquivos órfãos ou de cápsulas já abertas)
create policy "woke_caps_delete" on storage.objects for delete to authenticated
  using (bucket_id = 'woke-capsules' and (storage.foldername(name))[1] = auth.uid()::text
    and not exists (select 1 from public.woke_capsules c where c.id::text = (storage.foldername(name))[2] and c.open_at > now()));

-- ===== Rascunhos da cápsula do tempo =====
-- Rascunho não é lacrado: dá para ler, editar e apagar à vontade (só você, na sua conta).
create table if not exists public.woke_capsule_drafts (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title      text not null default '' check (char_length(title) <= 80),
  open_at    timestamptz,
  body       text not null default '' check (char_length(body) <= 20000),
  files      jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.woke_capsule_drafts enable row level security;
drop policy if exists "capd_select" on public.woke_capsule_drafts;
drop policy if exists "capd_insert" on public.woke_capsule_drafts;
drop policy if exists "capd_update" on public.woke_capsule_drafts;
drop policy if exists "capd_delete" on public.woke_capsule_drafts;
create policy "capd_select" on public.woke_capsule_drafts for select to authenticated using (user_id = auth.uid());
create policy "capd_insert" on public.woke_capsule_drafts for insert to authenticated with check (user_id = auth.uid());
create policy "capd_update" on public.woke_capsule_drafts for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "capd_delete" on public.woke_capsule_drafts for delete to authenticated using (user_id = auth.uid());
grant select, insert, update, delete on public.woke_capsule_drafts to authenticated;

create or replace function public.woke_draft_touch() returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end $$;
drop trigger if exists woke_draft_touch on public.woke_capsule_drafts;
create trigger woke_draft_touch before update on public.woke_capsule_drafts for each row execute function public.woke_draft_touch();

-- arquivos de rascunho ficam em woke-capsules/<usuário>/d-<id do rascunho>/ e podem ser lidos a qualquer hora
drop policy if exists "woke_caps_select_draft" on storage.objects;
create policy "woke_caps_select_draft" on storage.objects for select to authenticated
  using (bucket_id = 'woke-capsules' and (storage.foldername(name))[1] = auth.uid()::text and (storage.foldername(name))[2] like 'd-%');
