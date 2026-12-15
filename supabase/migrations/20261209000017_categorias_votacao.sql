-- 17: categorias da votação + votação 2026 (Rodrigo 08–09/12/2026, plano-votacao etapa 1).
-- Pesos ficam no banco (array por posição): mudar a escala = update, sem código.
-- Melhor lançamento NÃO é categoria: é calculado no resultado (item escolhido por mais pessoas).

create table if not exists public.poll_categorias (
  id         bigint generated always as identity primary key,
  poll_id    bigint      not null references public.polls (id) on delete cascade,
  codigo     text        not null,
  nome       text        not null,
  alvo       text        not null check (alvo in ('figura', 'baf', 'roleplay', 'wave', 'pack')),
  max_itens  smallint    not null check (max_itens between 1 and 10),
  pesos      smallint[]  not null,            -- pesos[1] = pontos do 1º lugar, ...
  positiva   boolean     not null default true, -- false = piores (fora do melhor lançamento)
  ordem      smallint    not null default 0,
  criado_em  timestamptz not null default now(),
  unique (poll_id, codigo),
  check (cardinality(pesos) = max_itens),
  check (0 < all (pesos))
);

alter table public.poll_categorias enable row level security;

drop policy if exists poll_categorias_leitura on public.poll_categorias;
create policy poll_categorias_leitura on public.poll_categorias
  for select to anon, authenticated using (true);

-- Votação 2026: abre 01/01/2027 00:00 e encerra no fim do dia 01/02/2027 (horário de Brasília).
-- Para mudar as datas: update public.polls set abre_em = ..., encerra_em = ... where linha = 'Marvel Legends' and ano = 2026;
insert into public.polls (nome, ano, linha, abre_em, encerra_em)
values ('Marvel Legends of the Year 2026', 2026, 'Marvel Legends',
        '2027-01-01 00:00:00-03', '2027-02-02 00:00:00-03')
on conflict (linha, ano) do nothing;

insert into public.poll_categorias (poll_id, codigo, nome, alvo, max_itens, pesos, positiva, ordem)
select p.id, c.codigo, c.nome, c.alvo, c.max_itens, c.pesos::smallint[], c.positiva, c.ordem
  from public.polls p
 cross join (values
   ('top10',       'Top 10 figuras', 'figura',   10, '{12,10,8,7,6,5,4,3,2,1}', true,  1),
   ('melhor_baf',  'Melhor BAF',     'baf',       1, '{1}',                     true,  2),
   ('melhor_wave', 'Melhor wave',    'wave',      1, '{1}',                     true,  3),
   ('melhor_pack', 'Melhor pack',    'pack',      1, '{1}',                     true,  4),
   ('melhor_prop', 'Melhor prop',    'roleplay',  1, '{1}',                     true,  5),
   ('piores',      'Piores figuras', 'figura',    3, '{5,4,3}',                 false, 6)
 ) as c (codigo, nome, alvo, max_itens, pesos, positiva, ordem)
 where p.linha = 'Marvel Legends' and p.ano = 2026
on conflict (poll_id, codigo) do nothing;
