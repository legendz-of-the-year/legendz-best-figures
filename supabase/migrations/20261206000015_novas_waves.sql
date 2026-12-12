-- Novas waves (regra do Rodrigo, 06/12/2026): figuras vendidas separadas (não packs)
-- e do mesmo tema viram uma wave.

update public.figures set wave = 'Spider-Man: Brand New Day' where id in (1444, 1445, 1446);
update public.figures set wave = 'Spider-Man: No Way Home'   where id in (1451, 1500, 1516);
update public.figures set wave = 'Daredevil: Born Again'     where id in (1476, 1484);
update public.figures set wave = 'Marvel Rivals'             where id in (1491, 1506);   -- os demais Rivals são 2-packs
update public.figures set wave = 'Maximum Series'            where id in (1443, 1504);
update public.figures set wave = 'X-Men ''97'                where id in (1464, 1417);
-- singles do filme Deadpool & Wolverine entram na wave do mesmo tema (Dogpool é pack, fica fora)
update public.figures set wave = 'Deadpool & Wolverine'      where id in (1473, 1477, 1509);
