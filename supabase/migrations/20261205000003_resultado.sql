-- 3/3: resultado geral
-- A view roda com permissão do dono (ignora RLS para somar os votos de todos),
-- mas só devolve linhas de votações já encerradas.

create or replace view public.resultado_geral
with (security_invoker = false) as
select
  p.id                                   as poll_id,
  f.id                                   as figure_id,
  f.nome,
  f.onda,
  f.pack,
  f.caminho_imagem,
  sum(bi.pontos)::int                    as pontos,
  count(*)::int                          as votos,
  count(*) filter (where bi.posicao = 1)::int as primeiros_lugares,
  rank() over (
    partition by p.id
    order by sum(bi.pontos) desc,
             count(*) filter (where bi.posicao = 1) desc
  )                                      as colocacao
from public.ballot_items bi
join public.ballots b on b.id = bi.ballot_id
join public.polls   p on p.id = b.poll_id
join public.figures f on f.id = bi.figure_id
where now() >= p.encerra_em
group by p.id, f.id;

grant select on public.resultado_geral to anon, authenticated;
