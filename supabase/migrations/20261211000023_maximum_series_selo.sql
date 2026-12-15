-- 23: "Maximum Series" é um selo, não uma wave (Rodrigo, 11/12/2026).
-- Desfaz o que a 015 fez para essas duas figuras. Elas continuam na aba Figuras,
-- identificadas pela onda "Maximum Series".
update public.figures set wave = null where id in (1443, 1504); -- Thor & Throg; Symbiote Spider-Man
