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
