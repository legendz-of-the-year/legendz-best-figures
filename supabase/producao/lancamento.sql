-- SÓ PRODUÇÃO (ibqdkheypgqbybdqchip). Não é migração: não roda no dev (bmmqokntsjwnlgijkveb).
-- Rodar logo depois do "db push" na produção e de novo antes de divulgar (é idempotente).
-- Desfaz a migração 025 (abertura de teste) e apaga qualquer voto de teste.
-- Um único comando (o "supabase db query" não aceita vários): atualiza, apaga e mostra o resultado.
with p as (
  update public.polls
     set abre_em    = '2027-01-01 00:00:00-03',  -- abre 01/01/2027 00:00 (Brasília)
         encerra_em = '2027-02-02 00:00:00-03'   -- encerra no fim do dia 01/02/2027
   where linha = 'Marvel Legends' and ano = 2026
  returning id, nome, abre_em, encerra_em
), d as (
  -- As escolhas (ballot_items, ballot_escolhas) saem junto, por cascade.
  delete from public.ballots where poll_id in (select id from p) returning 1
)
select nome,
       abre_em    at time zone 'America/Sao_Paulo' as abre_brt,
       encerra_em at time zone 'America/Sao_Paulo' as encerra_brt,
       (select count(*) from d) as votos_apagados
  from p;
