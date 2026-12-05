-- 5: decisões do Rodrigo (05/12/2026) sobre as figuras pendentes da auditoria
-- 1532 "Wolverine (a identificar)": registro genérico, sai da lista.
-- As outras 7 que estavam inativas passam a valer na votação.

delete from public.figures where id = 1532;

update public.figures
   set ativa = true
 where id in (1451, 1500, 1514, 1516, 1518, 1519, 1521);
