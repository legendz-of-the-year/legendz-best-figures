-- 26: resultado com desempate e menções (Rodrigo, 11/12/2026).
-- Usa o voto novo (ballot_escolhas, migração 019), uma classificação por categoria
-- (Top 10, Piores, Melhor wave/pack/BAF/prop). Ordem:
--   1. mais pontos
--   2. desempate: mais vezes em 1º lugar
--   3. depois: em mais listas (menções)
--   4. depois: mais vezes em 2º lugar
-- "Melhor lançamento" não é categoria (nunca foi), então não há nada a desativar.
-- Só mostra votações já encerradas. A view antiga resultado_geral (ballot_items) fica como está.

create or replace view public.resultado_categorias
with (security_invoker = false) as
select
  p.id                                             as poll_id,
  c.codigo                                         as categoria,
  c.nome                                           as categoria_nome,
  c.ordem                                          as categoria_ordem,
  coalesce(e.figure_id, e.colecao_id)              as item_id,
  coalesce(f.nome, co.nome)                        as nome,
  coalesce(f.caminho_imagem, co.caminho_imagem)    as caminho_imagem,
  sum(e.pontos)::int                               as pontos,
  count(*)::int                                    as mencoes,
  count(*) filter (where e.posicao = 1)::int       as primeiros_lugares,
  count(*) filter (where e.posicao = 2)::int       as segundos_lugares,
  rank() over (
    partition by p.id, c.id
    order by sum(e.pontos) desc,
             count(*) filter (where e.posicao = 1) desc,
             count(*) desc,
             count(*) filter (where e.posicao = 2) desc
  )                                                as colocacao
from public.ballot_escolhas e
join public.ballots         b  on b.id = e.ballot_id
join public.polls           p  on p.id = b.poll_id
join public.poll_categorias c  on c.id = e.categoria_id
left join public.figures    f  on f.id = e.figure_id
left join public.colecoes   co on co.id = e.colecao_id
where now() >= p.encerra_em
group by p.id, c.id, c.codigo, c.nome, c.ordem,
         coalesce(e.figure_id, e.colecao_id),
         coalesce(f.nome, co.nome), coalesce(f.caminho_imagem, co.caminho_imagem);

revoke all on public.resultado_categorias from public;
grant select on public.resultado_categorias to anon, authenticated;
