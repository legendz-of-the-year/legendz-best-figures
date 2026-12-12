-- Peça do Build-A-Figure (BAF) que vem com cada figura das waves BAF de 2026.
-- Fontes: reviews da Toy Hype USA (Box) e fichas da ActionFigure411/Legendsverse (Executioner).
-- Figuras com peça desconhecida ou sem peça ficam com baf_peca nulo.

alter table public.figures add column if not exists baf_peca text;

comment on column public.figures.baf_peca is 'Peça do BAF que acompanha a figura (ex.: "Braço esquerdo + mão extra"). Nulo = sem peça ou desconhecida.';

-- Wave Box BAF (Box, Alpha Flight)
update public.figures set baf_peca = 'Cabeça'                   where id = 1433; -- Lady Deadpool
update public.figures set baf_peca = 'Perna esquerda'           where id = 1431; -- Ghost Rider (Robbie Reyes)
update public.figures set baf_peca = 'Braço direito + mão extra' where id = 1432; -- Hawkeye (Dark Avengers / Bullseye)
update public.figures set baf_peca = 'Tronco'                   where id = 1434; -- Marrina
update public.figures set baf_peca = 'Perna direita'            where id = 1435; -- Psylocke (X-Men Outback) — confirmado pelo Rodrigo
update public.figures set baf_peca = 'Braço esquerdo + mão extra' where id = 1436; -- U.S. Agent (Force Works)
-- 1437 Ultimate Wolverine: sem peça do BAF (confirmado pelo Rodrigo; vem 2x na caixa de loja)

-- Wave Executioner BAF
update public.figures set baf_peca = 'Tronco'          where id = 1535; -- Enchantress
update public.figures set baf_peca = 'Perna direita'   where id = 1534; -- Spider-Man (Dark Avengers)
update public.figures set baf_peca = 'Perna esquerda'  where id = 1533; -- Phantom Rider
update public.figures set baf_peca = 'Braço direito'   where id = 1538; -- Warbow
update public.figures set baf_peca = 'Braço esquerdo'  where id = 1539; -- Werewolf By Night
update public.figures set baf_peca = 'Cabeça + machado' where id = 1537; -- Iron Man (Mark 72)
-- 1536 Wolverine (WWII Logan): sem peça (vem 2x na caixa de loja; Executioner fecha com as 6 acima)
