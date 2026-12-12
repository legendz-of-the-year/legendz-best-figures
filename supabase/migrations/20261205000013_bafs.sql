-- BAFs (Build-A-Figure) de 2026 ganham aba própria no site: novo item_type 'baf' (fora da votação, como roleplay).
alter table public.figures drop constraint if exists figures_item_type_check;
alter table public.figures add constraint figures_item_type_check
  check (item_type in ('figure', 'roleplay', 'baf'));

insert into public.figures (id, nome, linha, onda, pack, item_type, ano, caminho_imagem, fonte_url, ativa, wave)
overriding system value values
  (1548, 'Executioner (BAF)', 'Marvel Legends', 'Executioner Build-A-Figure Wave - 2026', null, 'baf', 2026,
   '2026/figures/1548.jpg', 'https://legendsverse.com/checklist/marvel-legends/waves/executioner-277', true,
   'Executioner Build-A-Figure Wave'),
  (1549, 'Box (BAF)', 'Marvel Legends', 'Box Build-A-Figure Wave - 2026', null, 'baf', 2026,
   '2026/figures/1549.jpg', 'https://marveltoynews.com/marvel-legends-box-build-a-figure-series-up-for-order-psylocke', true,
   'Box Build-A-Figure Wave')
on conflict (id) do nothing;

select setval(pg_get_serial_sequence('public.figures', 'id'), greatest((select max(id) from public.figures), 1));
