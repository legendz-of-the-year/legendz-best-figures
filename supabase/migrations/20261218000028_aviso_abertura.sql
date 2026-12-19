-- 28: aviso por e-mail quando a votação abrir (Rodrigo, 18/12/2026).
-- O cadastro usa o login que já existe (Google ou link por e-mail); a pessoa marca no perfil
-- "Me avise por e-mail quando a votação abrir". O e-mail fica só no auth.users (não é copiado).
-- O envio na abertura é feito à parte, lendo quem tem avisar_abertura = true.

alter table public.perfis add column if not exists avisar_abertura boolean not null default false;
alter table public.perfis add column if not exists avisado_em timestamptz; -- quando o aviso foi enviado
