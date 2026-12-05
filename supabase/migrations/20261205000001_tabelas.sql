-- 1/3: tabelas da votação "Figura do Ano"

-- Figuras (só dados; imagens ficam no R2, aqui vai o caminho relativo)
create table public.figures (
  id              bigint generated always as identity primary key,
  nome            text        not null,
  linha           text        not null default 'Marvel Legends',
  onda            text,                       -- onda / série
  pack            text,                       -- nome do pack, se vier em pack
  item_type       text        not null default 'figure'
                              check (item_type in ('figure', 'roleplay')),
  ano             int         not null,
  caminho_imagem  text,                       -- ex.: 2026/figures/123.jpg
  fonte_url       text,
  ativa           boolean     not null default true,
  criado_em       timestamptz not null default now()
);
create index figures_linha_ano_idx on public.figures (linha, ano) where ativa;

-- Imagens extras de cada figura
create table public.figure_images (
  id         bigint generated always as identity primary key,
  figure_id  bigint not null references public.figures (id) on delete cascade,
  caminho    text   not null,
  ordem      int    not null default 0,
  unique (figure_id, caminho)
);

-- Votações (uma por linha/ano)
create table public.polls (
  id          bigint generated always as identity primary key,
  nome        text        not null,
  ano         int         not null,
  linha       text        not null default 'Marvel Legends',
  abre_em     timestamptz not null,
  encerra_em  timestamptz not null,
  criado_em   timestamptz not null default now(),
  check (encerra_em > abre_em),
  unique (linha, ano)
);

-- Cédula: uma por pessoa por votação
create table public.ballots (
  id             bigint generated always as identity primary key,
  poll_id        bigint      not null references public.polls (id) on delete cascade,
  user_id        uuid        not null default auth.uid()
                             references auth.users (id) on delete cascade,
  criado_em      timestamptz not null default now(),
  atualizado_em  timestamptz not null default now(),
  unique (poll_id, user_id)
);

-- Itens da cédula: posição 1..10, pontos = 11 - posição
create table public.ballot_items (
  ballot_id  bigint   not null references public.ballots (id) on delete cascade,
  figure_id  bigint   not null references public.figures (id),
  posicao    smallint not null check (posicao between 1 and 10),
  pontos     smallint generated always as (11 - posicao) stored,
  primary key (ballot_id, posicao),
  unique (ballot_id, figure_id)
);
create index ballot_items_figure_idx on public.ballot_items (figure_id);

-- Só aceita figura ativa, do tipo 'figure', da mesma linha/ano da votação
create or replace function public.validar_ballot_item()
returns trigger language plpgsql as $$
begin
  if not exists (
    select 1
    from public.ballots b
    join public.polls   p on p.id = b.poll_id
    join public.figures f on f.id = new.figure_id
    where b.id = new.ballot_id
      and f.ativa
      and f.item_type = 'figure'
      and f.linha = p.linha
      and f.ano   = p.ano
  ) then
    raise exception 'Figura % não pode ser votada nesta votação', new.figure_id;
  end if;
  return new;
end $$;

create trigger ballot_items_validar
before insert or update on public.ballot_items
for each row execute function public.validar_ballot_item();

-- Atualiza ballots.atualizado_em quando os itens mudam
create or replace function public.tocar_ballot()
returns trigger language plpgsql as $$
begin
  update public.ballots
     set atualizado_em = now()
   where id = coalesce(new.ballot_id, old.ballot_id);
  return null;
end $$;

create trigger ballot_items_tocar
after insert or update or delete on public.ballot_items
for each row execute function public.tocar_ballot();
