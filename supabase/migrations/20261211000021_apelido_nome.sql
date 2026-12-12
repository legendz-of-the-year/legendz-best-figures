-- 21: o perfil passa a aceitar "Apelido/Nome" (Rodrigo, 11/12/2026).
-- Antes (018): só [A-Za-z0-9_.], 3 a 20 caracteres, sem espaço nem acento.
-- Agora: letras com acento, números, _ . ' - e espaços simples entre palavras; 2 a 30 caracteres.
-- Continua único sem diferenciar maiúsculas (índice perfis_apelido_unico em lower(apelido), da 018).

alter table public.perfis drop constraint if exists perfis_apelido_check;

alter table public.perfis add constraint perfis_apelido_check check (
  char_length(apelido) between 2 and 30
  and apelido ~ '^[A-Za-zÀ-ÖØ-öø-ÿ0-9_.''-]+( [A-Za-zÀ-ÖØ-öø-ÿ0-9_.''-]+)*$'
);

create or replace function public.apelido_disponivel(p_apelido text)
returns boolean language sql stable security definer set search_path = public as $$
  select char_length(p_apelido) between 2 and 30
     and p_apelido ~ '^[A-Za-zÀ-ÖØ-öø-ÿ0-9_.''-]+( [A-Za-zÀ-ÖØ-öø-ÿ0-9_.''-]+)*$'
     and not exists (select 1 from public.perfis
                      where lower(apelido) = lower(p_apelido)
                        and user_id is distinct from auth.uid());
$$;
revoke execute on function public.apelido_disponivel(text) from public, anon;
grant  execute on function public.apelido_disponivel(text) to authenticated;
