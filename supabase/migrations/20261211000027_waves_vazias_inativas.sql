-- 27: waves que deixaram de existir na revisão (Rodrigo, 11/12/2026) ficam inativas.
-- Maximum Series (selo), No Way Home e X-Men '97 (só tema) e Daredevil: Born Again (virou 2-pack)
-- não têm mais figuras; inativas, não aparecem e não podem receber voto em "Melhor wave".
-- Não apaga nada: se uma voltar a ter figuras, basta ativar de novo.
update public.colecoes c
   set ativa = false
 where c.tipo = 'wave'
   and not exists (select 1 from public.figures f where f.wave_id = c.id);
