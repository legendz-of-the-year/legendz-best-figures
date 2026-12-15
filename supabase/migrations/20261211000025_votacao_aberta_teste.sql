-- 25: votação aberta desde já para TESTE (Rodrigo, 11/12/2026: "por enquanto abra, estamos em teste").
-- O fim continua no fim do dia 01/02/2027 (horário de Brasília).
-- Para voltar à abertura oficial depois dos testes, criar migração nova com:
--   update public.polls set abre_em = '2027-01-01 00:00:00-03' where linha = 'Marvel Legends' and ano = 2026;
update public.polls set abre_em = '2026-12-01 00:00:00-03'
 where linha = 'Marvel Legends' and ano = 2026;
