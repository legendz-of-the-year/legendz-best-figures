-- 16: waves e packs viram registros próprios (Rodrigo 09/12/2026, plano-votacao etapa 1).
-- Motivo: as categorias "melhor wave" e "melhor pack" votam numa coleção, não numa figura.
-- As colunas texto figures.wave e figures.pack continuam (o site usa); wave_id/pack_id são
-- preenchidos a partir delas e mantidos em sincronia por trigger.

create table if not exists public.colecoes (
  id              bigint generated always as identity primary key,
  tipo            text        not null check (tipo in ('wave', 'pack')),
  nome            text        not null,
  linha           text        not null default 'Marvel Legends',
  ano             int         not null,
  caminho_imagem  text,                       -- imagem da coleção (opcional; definir depois)
  ativa           boolean     not null default true,
  criado_em       timestamptz not null default now(),
  unique (tipo, nome, linha, ano)
);

alter table public.figures add column if not exists wave_id bigint references public.colecoes (id);
alter table public.figures add column if not exists pack_id bigint references public.colecoes (id);
create index if not exists figures_wave_id_idx on public.figures (wave_id);
create index if not exists figures_pack_id_idx on public.figures (pack_id);

-- Cria as coleções a partir dos textos atuais
insert into public.colecoes (tipo, nome, linha, ano)
select distinct 'wave', wave, linha, ano from public.figures where wave is not null
union
select distinct 'pack', pack, linha, ano from public.figures where pack is not null
on conflict (tipo, nome, linha, ano) do nothing;

update public.figures f
   set wave_id = c.id
  from public.colecoes c
 where c.tipo = 'wave' and c.nome = f.wave and c.linha = f.linha and c.ano = f.ano;

update public.figures f
   set pack_id = c.id
  from public.colecoes c
 where c.tipo = 'pack' and c.nome = f.pack and c.linha = f.linha and c.ano = f.ano;

-- Sincronia: ao inserir/alterar wave ou pack (texto), cria a coleção se faltar e liga o id.
create or replace function public.sincronizar_colecoes()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.wave is null then
    new.wave_id := null;
  else
    insert into public.colecoes (tipo, nome, linha, ano)
    values ('wave', new.wave, new.linha, new.ano)
    on conflict (tipo, nome, linha, ano) do nothing;
    select id into new.wave_id from public.colecoes
     where tipo = 'wave' and nome = new.wave and linha = new.linha and ano = new.ano;
  end if;

  if new.pack is null then
    new.pack_id := null;
  else
    insert into public.colecoes (tipo, nome, linha, ano)
    values ('pack', new.pack, new.linha, new.ano)
    on conflict (tipo, nome, linha, ano) do nothing;
    select id into new.pack_id from public.colecoes
     where tipo = 'pack' and nome = new.pack and linha = new.linha and ano = new.ano;
  end if;

  return new;
end $$;

drop trigger if exists figures_sincronizar_colecoes on public.figures;
create trigger figures_sincronizar_colecoes
before insert or update of wave, pack, linha, ano on public.figures
for each row execute function public.sincronizar_colecoes();

-- Leitura pública; escrita só pelo painel/SQL (sem policy de escrita)
alter table public.colecoes enable row level security;

drop policy if exists colecoes_leitura on public.colecoes;
create policy colecoes_leitura on public.colecoes
  for select to anon, authenticated using (ativa);
