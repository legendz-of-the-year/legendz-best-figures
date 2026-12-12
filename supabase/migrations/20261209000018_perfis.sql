-- 18: perfil da pessoa (Rodrigo 07–09/12/2026, plano-votacao etapa 2).
-- Só APELIDO (nunca nome real) + foto opcional. E-mail fica no auth.users (não é copiado).
-- Cada um lê/edita só o próprio perfil. O apelido só aparece para outros via voto_publico().

create table if not exists public.perfis (
  user_id        uuid        primary key references auth.users (id) on delete cascade,
  apelido        text        not null check (apelido ~ '^[A-Za-z0-9_.]{3,20}$'),
  avatar_path    text,       -- caminho no bucket 'avatares': <user_id>/<arquivo>
  criado_em      timestamptz not null default now(),
  atualizado_em  timestamptz not null default now(),
  check (avatar_path is null or avatar_path like user_id::text || '/%')
);
create unique index if not exists perfis_apelido_unico on public.perfis (lower(apelido));

create or replace function public.tocar_perfil()
returns trigger language plpgsql as $$
begin
  new.atualizado_em := now();
  return new;
end $$;

drop trigger if exists perfis_tocar on public.perfis;
create trigger perfis_tocar before update on public.perfis
for each row execute function public.tocar_perfil();

alter table public.perfis enable row level security;

drop policy if exists perfis_ver_proprio on public.perfis;
create policy perfis_ver_proprio on public.perfis
  for select to authenticated using (user_id = auth.uid());

drop policy if exists perfis_criar_proprio on public.perfis;
create policy perfis_criar_proprio on public.perfis
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists perfis_alterar_proprio on public.perfis;
create policy perfis_alterar_proprio on public.perfis
  for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

revoke all on public.perfis from anon;
revoke delete, truncate, references, trigger on public.perfis from authenticated;

-- Apelido livre? (para a tela de cadastro avisar antes de salvar)
create or replace function public.apelido_disponivel(p_apelido text)
returns boolean language sql stable security definer set search_path = public as $$
  select p_apelido ~ '^[A-Za-z0-9_.]{3,20}$'
     and not exists (select 1 from public.perfis
                      where lower(apelido) = lower(p_apelido)
                        and user_id is distinct from auth.uid());
$$;
revoke execute on function public.apelido_disponivel(text) from public, anon;
grant  execute on function public.apelido_disponivel(text) to authenticated;

-- Excluir a própria conta (LGPD): apaga login, perfil e votos (cascade).
create or replace function public.excluir_minha_conta()
returns void language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Faça login para excluir a conta.';
  end if;
  delete from auth.users where id = v_uid;
end $$;
revoke execute on function public.excluir_minha_conta() from public, anon;
grant  execute on function public.excluir_minha_conta() to authenticated;

-- Fotos de perfil: bucket público para leitura, até 300 KB, só imagem.
-- Cada pessoa só grava/apaga dentro da pasta <seu user_id>/.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatares', 'avatares', true, 307200, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

drop policy if exists avatares_ver_propria_pasta on storage.objects;
create policy avatares_ver_propria_pasta on storage.objects
  for select to authenticated
  using (bucket_id = 'avatares' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists avatares_gravar_propria_pasta on storage.objects;
create policy avatares_gravar_propria_pasta on storage.objects
  for insert to authenticated
  with check (bucket_id = 'avatares' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists avatares_alterar_propria_pasta on storage.objects;
create policy avatares_alterar_propria_pasta on storage.objects
  for update to authenticated
  using      (bucket_id = 'avatares' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'avatares' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists avatares_apagar_propria_pasta on storage.objects;
create policy avatares_apagar_propria_pasta on storage.objects
  for delete to authenticated
  using (bucket_id = 'avatares' and (storage.foldername(name))[1] = auth.uid()::text);
