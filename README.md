# legendz-best-figures-db

Esquema do banco da votação "Figura do Ano" (Supabase `bmmqokntsjwnlgijkveb`).

Rodar no SQL Editor, nesta ordem:

1. `supabase/migrations/20261205000001_tabelas.sql`
2. `supabase/migrations/20261205000002_rls.sql`
3. `supabase/migrations/20261205000003_resultado.sql`

Pontos: 1º = 10 ... 10º = 1. Resultado só aparece depois de `polls.encerra_em`.
