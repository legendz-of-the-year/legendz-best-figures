-- 29: votação 2026 vai de 01/01/2027 a 31/01/2027 (Rodrigo, 18/12/2026); resultado em 01/02/2027.
-- Muda só o encerramento: 01/02/2027 00:00 de Brasília = fim do dia 31/01. A abertura não muda
-- (no dev está aberta para teste, migração 025; na produção é 01/01/2027).
update public.polls
   set encerra_em = timestamptz '2027-02-01 00:00:00 America/Sao_Paulo'
 where linha = 'Marvel Legends' and ano = 2026;
