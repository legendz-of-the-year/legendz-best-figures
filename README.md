# legendz-best-figures-db

Esquema do banco da votação "Figura do Ano" (Supabase `bmmqokntsjwnlgijkveb`).

Rodar no SQL Editor, nesta ordem:

1. `supabase/migrations/20261205000001_tabelas.sql`
2. `supabase/migrations/20261205000002_rls.sql`
3. `supabase/migrations/20261205000003_resultado.sql`

Pontos: 1º = 10 ... 10º = 1. Resultado só aparece depois de `polls.encerra_em`.

## ⚠️ Antes do lançamento oficial (votação de teste aberta)

Desde 11/12/2026 a votação 2026 está aberta para TESTE (migração `20261211000025_votacao_aberta_teste.sql`,
abertura em 01/12/2026; fim continua no fim do dia 01/02/2027). Antes de divulgar, criar uma migração NOVA que:

1. volte a abertura oficial:
   `update public.polls set abre_em = '2027-01-01 00:00:00-03' where linha = 'Marvel Legends' and ano = 2026;`
2. apague os votos de teste (as escolhas saem junto, por cascade):
   `delete from public.ballots where poll_id = (select id from public.polls where linha = 'Marvel Legends' and ano = 2026);`

## Ambientes

| Ambiente | Projeto Supabase | Uso |
|---|---|---|
| DEV | `bmmqokntsjwnlgijkveb` | localhost, votação de teste aberta |
| PRODUÇÃO | `ibqdkheypgqbybdqchip` | marvellegends.com.br |

O `supabase/.temp/project-ref` aponta para o DEV. Na produção use sempre `--remote=<URI>` (não relinkar).

Aplicar migrações na produção (a URI leva a senha do banco: cole só no terminal, nunca em arquivo):

```
supabase db push --remote="<Session pooler URI da produção>"
supabase db query --remote="<mesma URI>" -f supabase/producao/lancamento.sql
```

`supabase/producao/lancamento.sql` é só da produção: abertura 01/01/2027 00:00 BRT, fim no fim do dia
01/02/2027 e zero votos. Rodar de novo antes de divulgar.
