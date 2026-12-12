-- Imagens otimizadas (800 px, JPEG): as 9 que eram PNG agora têm versão .jpg no R2.
update public.figures
   set caminho_imagem = replace(caminho_imagem, '.png', '.jpg')
 where id in (1431, 1432, 1433, 1434, 1435, 1436, 1437, 1491, 1506)
   and caminho_imagem like '%.png';
