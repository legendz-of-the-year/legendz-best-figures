-- Sentinels (Variants) vira 2-pack: Green Sentinel (1520) + Blue Sentinel (1547), pedido do Rodrigo.
update public.figures
   set nome = 'Green Sentinel',
       pack = 'Green Sentinel & Blue Sentinel 2-pack',
       caminho_imagem = '2026/figures/1520.jpg'
 where id = 1520;

insert into public.figures (id, nome, linha, onda, pack, item_type, ano, caminho_imagem, fonte_url, ativa)
overriding system value
select 1547, 'Blue Sentinel', linha, onda, 'Green Sentinel & Blue Sentinel 2-pack', item_type, ano,
       '2026/figures/1547.jpg', fonte_url, ativa
  from public.figures
 where id = 1520
on conflict (id) do nothing;

select setval(pg_get_serial_sequence('public.figures', 'id'), greatest((select max(id) from public.figures), 1));
