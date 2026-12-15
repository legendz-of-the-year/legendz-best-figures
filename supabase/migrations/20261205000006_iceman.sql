-- 6: Iceman (Secret Wars Wave 2), aprovado pelo Rodrigo em 05/12/2026.
-- Pre-venda out/2025, entregue em 2026 (LegendsVerse/ActionFigure411). Sem imagem por enquanto.
insert into public.figures (id, nome, onda, pack, item_type, ano, caminho_imagem, fonte_url, ativa)
overriding system value values
  (1428, 'Iceman (Secret Wars)', 'Secret Wars Wave 2 - 2026', null, 'figure', 2026, null,
   'https://www.actionfigure411.com/marvel/marvel-legends-secret-wars-iceman-12149.php', true)
on conflict (id) do nothing;
