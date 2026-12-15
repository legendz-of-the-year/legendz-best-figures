-- 7: coluna wave (Rodrigo 05/12/2026). So waves reais; singles, exclusivos,
-- packs e lancamentos avulsos ficam com wave = null (aparecem so em Figuras/Packs).
alter table public.figures add column if not exists wave text;
update public.figures set wave = 'Avengers: Doomsday Wave 1' where id in (1447, 1448, 1449, 1450, 1453, 1456, 1460);
update public.figures set wave = 'Box Build-A-Figure Wave' where id between 1431 and 1437;
update public.figures set wave = 'Executioner Build-A-Figure Wave' where id between 1533 and 1539;
update public.figures set wave = 'Secret Wars Wave 2' where id between 1424 and 1430;
update public.figures set wave = 'Magic: The Gathering Wave 2' where id between 1510 and 1513;
update public.figures set wave = 'Deadpool & Wolverine' where id between 1410 and 1415;
