-- 2/3: segurança (RLS)
-- Figuras e votações: leitura pública. Escrita só pelo painel/SQL Editor (sem policy).
-- Voto: cada pessoa vê só o seu; altera só enquanto a votação está aberta.

alter table public.figures       enable row level security;
alter table public.figure_images enable row level security;
alter table public.polls         enable row level security;
alter table public.ballots       enable row level security;
alter table public.ballot_items  enable row level security;

create policy figures_leitura on public.figures
  for select to anon, authenticated using (ativa);

create policy figure_images_leitura on public.figure_images
  for select to anon, authenticated using (true);

create policy polls_leitura on public.polls
  for select to anon, authenticated using (true);

-- Votação aberta agora?
create or replace function public.votacao_aberta(p_poll_id bigint)
returns boolean language sql stable as $$
  select exists (
    select 1 from public.polls
    where id = p_poll_id and now() >= abre_em and now() < encerra_em
  );
$$;

-- A cédula é minha e a votação está aberta?
create or replace function public.minha_cedula_aberta(p_ballot_id bigint)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.ballots b
    where b.id = p_ballot_id
      and b.user_id = auth.uid()
      and public.votacao_aberta(b.poll_id)
  );
$$;

-- ballots
create policy ballots_ver_proprio on public.ballots
  for select to authenticated using (user_id = auth.uid());

create policy ballots_criar on public.ballots
  for insert to authenticated
  with check (user_id = auth.uid() and public.votacao_aberta(poll_id));

create policy ballots_alterar on public.ballots
  for update to authenticated
  using      (user_id = auth.uid() and public.votacao_aberta(poll_id))
  with check (user_id = auth.uid() and public.votacao_aberta(poll_id));

create policy ballots_apagar on public.ballots
  for delete to authenticated
  using (user_id = auth.uid() and public.votacao_aberta(poll_id));

-- ballot_items
create policy ballot_items_ver_proprio on public.ballot_items
  for select to authenticated
  using (exists (select 1 from public.ballots b
                 where b.id = ballot_id and b.user_id = auth.uid()));

create policy ballot_items_criar on public.ballot_items
  for insert to authenticated with check (public.minha_cedula_aberta(ballot_id));

create policy ballot_items_alterar on public.ballot_items
  for update to authenticated
  using (public.minha_cedula_aberta(ballot_id))
  with check (public.minha_cedula_aberta(ballot_id));

create policy ballot_items_apagar on public.ballot_items
  for delete to authenticated using (public.minha_cedula_aberta(ballot_id));

-- Visitante sem login não mexe em voto
revoke all on public.ballots, public.ballot_items from anon;
