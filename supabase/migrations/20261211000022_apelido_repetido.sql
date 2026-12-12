-- 22: nome/apelido repetido é permitido (Rodrigo, 11/12/2026: "não precisa verificar se o nome está repetido").
-- Remove o índice único da 018 e faz apelido_disponivel() checar só o formato.

drop index if exists public.perfis_apelido_unico;

create or replace function public.apelido_disponivel(p_apelido text)
returns boolean language sql stable security definer set search_path = public as $$
  select char_length(p_apelido) between 2 and 30
     and p_apelido ~ '^[A-Za-zÀ-ÖØ-öø-ÿ0-9_.''-]+( [A-Za-zÀ-ÖØ-öø-ÿ0-9_.''-]+)*$';
$$;
revoke execute on function public.apelido_disponivel(text) from public, anon;
grant  execute on function public.apelido_disponivel(text) to authenticated;
