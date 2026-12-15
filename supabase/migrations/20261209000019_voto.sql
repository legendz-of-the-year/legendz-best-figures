-- 19: voto com categorias (Rodrigo 07–09/12/2026, plano-votacao etapa 2).
-- O voto SÓ é gravado pela função salvar_voto(): ela pega o usuário da sessão,
-- valida tudo no servidor e substitui o voto anterior (reenvio/duplo clique não duplica).
-- Ninguém escreve direto nas tabelas de voto.

-- Escolhas: uma linha por item escolhido em cada categoria
create table if not exists public.ballot_escolhas (
  ballot_id     bigint   not null references public.ballots (id) on delete cascade,
  categoria_id  bigint   not null references public.poll_categorias (id) on delete cascade,
  posicao       smallint not null check (posicao between 1 and 10),
  figure_id     bigint   references public.figures (id),
  colecao_id    bigint   references public.colecoes (id),
  pontos        smallint not null check (pontos > 0),   -- pesos[posicao] no momento do voto
  primary key (ballot_id, categoria_id, posicao),
  unique (ballot_id, categoria_id, figure_id),
  unique (ballot_id, categoria_id, colecao_id),
  check (num_nonnulls(figure_id, colecao_id) = 1)
);
create index if not exists ballot_escolhas_categoria_idx on public.ballot_escolhas (categoria_id);

-- Link público somente leitura (/v/<slug>): aleatório, não dá para adivinhar
alter table public.ballots add column if not exists slug_publico text
  not null default left(replace(gen_random_uuid()::text, '-', ''), 16);
create unique index if not exists ballots_slug_publico_idx on public.ballots (slug_publico);

-- Fecha a escrita direta: remove as policies antigas de escrita e os grants
drop policy if exists ballots_criar         on public.ballots;
drop policy if exists ballots_alterar       on public.ballots;
drop policy if exists ballots_apagar        on public.ballots;
drop policy if exists ballot_items_criar    on public.ballot_items;
drop policy if exists ballot_items_alterar  on public.ballot_items;
drop policy if exists ballot_items_apagar   on public.ballot_items;

alter table public.ballot_escolhas enable row level security;

drop policy if exists ballot_escolhas_ver_proprio on public.ballot_escolhas;
create policy ballot_escolhas_ver_proprio on public.ballot_escolhas
  for select to authenticated
  using (exists (select 1 from public.ballots b
                  where b.id = ballot_id and b.user_id = auth.uid()));

revoke all on public.ballots, public.ballot_items, public.ballot_escolhas from anon;
revoke insert, update, delete, truncate, references, trigger
    on public.ballots, public.ballot_items, public.ballot_escolhas from authenticated;
grant select on public.ballots, public.ballot_escolhas to authenticated;

-- Freio de abuso: no máx. 10 salvamentos por minuto por conta
create table if not exists public.voto_controle (
  user_id        uuid        primary key references auth.users (id) on delete cascade,
  janela_inicio  timestamptz not null default now(),
  contagem       int         not null default 0
);
alter table public.voto_controle enable row level security;   -- sem policy: só as funções acessam
revoke all on public.voto_controle from anon, authenticated;

-- ---------------------------------------------------------------------------
-- salvar_voto(poll, escolhas)
-- p_escolhas = objeto JSON: { "<codigo da categoria>": [id1, id2, ...], ... }
--   ids em ordem (1º, 2º, ...). Figura/BAF/prop = figures.id; wave/pack = colecoes.id.
--   Categoria ausente ou lista vazia = não votou nela (tudo é opcional).
--   Objeto vazio = apaga o voto.
-- Retorna { slug_publico, atualizado_em } (ou null se apagou).
-- ---------------------------------------------------------------------------
create or replace function public.salvar_voto(p_poll_id bigint, p_escolhas jsonb)
returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_uid       uuid := auth.uid();
  v_poll      public.polls%rowtype;
  v_cat       public.poll_categorias%rowtype;
  v_codigo    text;
  v_lista     jsonb;
  v_elem      jsonb;
  v_id        bigint;
  v_pos       int;
  v_total     int := 0;
  v_ids       bigint[];
  v_ok        boolean;
  v_ballot_id bigint;
  v_slug      text;
  v_quando    timestamptz;
  v_ctrl      public.voto_controle%rowtype;
begin
  -- 1. Login (usuário vem SEMPRE da sessão)
  if v_uid is null then
    raise exception 'Faça login para votar.' using errcode = '28000';
  end if;

  -- 2. Perfil com apelido
  if not exists (select 1 from public.perfis where user_id = v_uid) then
    raise exception 'Escolha um apelido antes de votar.' using errcode = 'P0001';
  end if;

  -- 3. Freio: 10 salvamentos por minuto
  insert into public.voto_controle (user_id) values (v_uid) on conflict (user_id) do nothing;
  select * into v_ctrl from public.voto_controle where user_id = v_uid for update;
  if v_ctrl.janela_inicio < now() - interval '1 minute' then
    update public.voto_controle set janela_inicio = now(), contagem = 1 where user_id = v_uid;
  elsif v_ctrl.contagem >= 10 then
    raise exception 'Muitas tentativas. Aguarde um minuto.' using errcode = 'P0001';
  else
    update public.voto_controle set contagem = contagem + 1 where user_id = v_uid;
  end if;

  -- 4. Votação existe e está aberta (hora do servidor)
  select * into v_poll from public.polls where id = p_poll_id;
  if not found then
    raise exception 'Votação não encontrada.' using errcode = 'P0001';
  end if;
  if now() < v_poll.abre_em then
    raise exception 'A votação ainda não abriu.' using errcode = 'P0001';
  end if;
  if now() >= v_poll.encerra_em then
    raise exception 'A votação está encerrada.' using errcode = 'P0001';
  end if;

  -- 5. Formato
  if p_escolhas is null or jsonb_typeof(p_escolhas) <> 'object' then
    raise exception 'Formato de voto inválido.' using errcode = '22023';
  end if;

  create temp table if not exists _escolhas (
    categoria_id bigint, positiva boolean, alvo text, posicao int, item_id bigint, pontos int
  ) on commit drop;
  truncate _escolhas;

  for v_codigo, v_lista in select key, value from jsonb_each(p_escolhas) loop
    select * into v_cat from public.poll_categorias
     where poll_id = p_poll_id and codigo = v_codigo;
    if not found then
      raise exception 'Categoria inválida: %', left(v_codigo, 40) using errcode = '22023';
    end if;
    if jsonb_typeof(v_lista) <> 'array' then
      raise exception 'Formato inválido na categoria %', v_cat.nome using errcode = '22023';
    end if;
    if jsonb_array_length(v_lista) > v_cat.max_itens then
      raise exception '% aceita no máximo % item(ns).', v_cat.nome, v_cat.max_itens using errcode = '22023';
    end if;

    v_pos := 0;
    v_ids := '{}';
    for v_elem in select value from jsonb_array_elements(v_lista) loop
      if jsonb_typeof(v_elem) <> 'number' or (v_elem #>> '{}') !~ '^[0-9]{1,12}$' then
        raise exception 'Item inválido em %', v_cat.nome using errcode = '22023';
      end if;
      v_id  := (v_elem #>> '{}')::bigint;
      v_pos := v_pos + 1;
      if v_id = any (v_ids) then
        raise exception 'Item repetido em %', v_cat.nome using errcode = '22023';
      end if;
      v_ids := v_ids || v_id;

      -- Item existe, está ativo, é do tipo certo e da mesma linha/ano da votação
      if v_cat.alvo in ('figura', 'baf', 'roleplay') then
        select exists (
          select 1 from public.figures f
           where f.id = v_id and f.ativa
             and f.linha = v_poll.linha and f.ano = v_poll.ano
             and f.item_type = case v_cat.alvo when 'figura' then 'figure' else v_cat.alvo end
        ) into v_ok;
      else
        select exists (
          select 1 from public.colecoes c
           where c.id = v_id and c.ativa and c.tipo = v_cat.alvo
             and c.linha = v_poll.linha and c.ano = v_poll.ano
        ) into v_ok;
      end if;
      if not v_ok then
        raise exception 'Item % não pode ser votado em %', v_id, v_cat.nome using errcode = '22023';
      end if;

      insert into _escolhas
      values (v_cat.id, v_cat.positiva, v_cat.alvo, v_pos, v_id, v_cat.pesos[v_pos]);
      v_total := v_total + 1;
    end loop;
  end loop;

  if v_total > 50 then
    raise exception 'Voto grande demais.' using errcode = '22023';
  end if;

  -- 6. Regra cruzada: o mesmo item não pode estar numa categoria positiva e nas piores
  if exists (
    select 1 from _escolhas a join _escolhas b
      on a.alvo = b.alvo and a.item_id = b.item_id and a.positiva and not b.positiva
  ) then
    raise exception 'Uma figura não pode estar no Top 10 e nas Piores ao mesmo tempo.' using errcode = '22023';
  end if;

  -- 7. Nada escolhido = apaga o voto
  if v_total = 0 then
    delete from public.ballots where poll_id = p_poll_id and user_id = v_uid;
    return null;
  end if;

  -- 8. Grava de forma idempotente: cria/atualiza a cédula e substitui as escolhas
  insert into public.ballots (poll_id, user_id)
  values (p_poll_id, v_uid)
  on conflict (poll_id, user_id) do update set atualizado_em = now()
  returning id, slug_publico, atualizado_em into v_ballot_id, v_slug, v_quando;

  delete from public.ballot_escolhas where ballot_id = v_ballot_id;

  insert into public.ballot_escolhas (ballot_id, categoria_id, posicao, figure_id, colecao_id, pontos)
  select v_ballot_id, e.categoria_id, e.posicao,
         case when e.alvo in ('wave', 'pack') then null else e.item_id end,
         case when e.alvo in ('wave', 'pack') then e.item_id end,
         e.pontos
    from _escolhas e;

  return jsonb_build_object('slug_publico', v_slug, 'atualizado_em', v_quando);
end $$;

revoke execute on function public.salvar_voto(bigint, jsonb) from public, anon;
grant  execute on function public.salvar_voto(bigint, jsonb) to authenticated;

-- ---------------------------------------------------------------------------
-- meu_voto(poll): o voto salvo da pessoa logada, no mesmo formato do salvar_voto
-- Retorna { escolhas: {codigo: [ids]}, slug_publico, atualizado_em } ou null.
-- ---------------------------------------------------------------------------
create or replace function public.meu_voto(p_poll_id bigint)
returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
           'escolhas', coalesce((
             select jsonb_object_agg(x.codigo, x.ids)
               from (select c.codigo,
                            jsonb_agg(coalesce(e.figure_id, e.colecao_id) order by e.posicao) as ids
                       from public.ballot_escolhas e
                       join public.poll_categorias c on c.id = e.categoria_id
                      where e.ballot_id = b.id
                      group by c.codigo) x), '{}'::jsonb),
           'slug_publico',  b.slug_publico,
           'atualizado_em', b.atualizado_em)
    from public.ballots b
   where b.poll_id = p_poll_id and b.user_id = auth.uid();
$$;

revoke execute on function public.meu_voto(bigint) from public, anon;
grant  execute on function public.meu_voto(bigint) to authenticated;

-- ---------------------------------------------------------------------------
-- voto_publico(slug): página de compartilhamento, somente leitura.
-- Mostra só apelido, foto e as escolhas (nome + imagem). Nunca e-mail ou id.
-- ---------------------------------------------------------------------------
create or replace function public.voto_publico(p_slug text)
returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
           'apelido',      pf.apelido,
           'avatar_path',  pf.avatar_path,
           'votacao',      p.nome,
           'atualizado_em', b.atualizado_em,
           'categorias', coalesce((
             select jsonb_agg(jsonb_build_object(
                      'codigo', c.codigo, 'nome', c.nome, 'itens', c.itens) order by c.ordem)
               from (select c.codigo, c.nome, c.ordem,
                            jsonb_agg(jsonb_build_object(
                              'posicao', e.posicao,
                              'nome',    coalesce(f.nome, co.nome),
                              'caminho_imagem', coalesce(f.caminho_imagem, co.caminho_imagem))
                              order by e.posicao) as itens
                       from public.ballot_escolhas e
                       join public.poll_categorias c on c.id = e.categoria_id
                       left join public.figures  f  on f.id  = e.figure_id
                       left join public.colecoes co on co.id = e.colecao_id
                      where e.ballot_id = b.id
                      group by c.codigo, c.nome, c.ordem) c), '[]'::jsonb))
    from public.ballots b
    join public.perfis  pf on pf.user_id = b.user_id
    join public.polls   p  on p.id = b.poll_id
   where p_slug ~ '^[0-9a-f]{16}$'
     and b.slug_publico = p_slug;
$$;

revoke execute on function public.voto_publico(text) from public;
grant  execute on function public.voto_publico(text) to anon, authenticated;
