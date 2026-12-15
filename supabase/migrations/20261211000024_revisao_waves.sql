-- 24: revisão das waves pela regra do Rodrigo (11/12/2026): wave = figuras LANÇADAS JUNTAS, não tema nem selo.
-- (Maximum Series já saiu na 023.)

-- Brand New Day: Punisher saiu depois; a wave fica só com Spider-Man (1445) e Hulk (1444).
update public.figures set wave = null where id = 1446; -- The Punisher (Brand New Day)

-- Deadpool & Wolverine: as 6 originais saíram juntas; Cavillrine, Concept Art e Wolverinepool foram outra pré-venda (jul/2026).
update public.figures set wave = 'Deadpool & Wolverine 2' where id in (1473, 1477, 1509);

-- Daredevil: Born Again: Daredevil + Jessica Jones são vendidos juntos, então são um 2-pack, não wave.
update public.figures set wave = null, pack = 'Daredevil & Jessica Jones 2-pack' where id in (1476, 1484);

-- No Way Home e X-Men '97: lançamentos separados, só tema.
update public.figures set wave = null where id in (1451, 1500, 1516); -- No Way Home
update public.figures set wave = null where id in (1464, 1417);       -- X-Men '97
