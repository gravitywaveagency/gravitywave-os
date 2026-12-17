-- ─────────────────────────────────────────────────────────────
-- GRAVITY WAVE OS · Portal — Fase 7 (personalización del cliente, sincronizada)
-- El cliente guarda el orden y qué tiles ve. Ejecutar una vez.
-- ─────────────────────────────────────────────────────────────

create table if not exists portal_prefs (
  id           uuid primary key default gen_random_uuid(),
  owner_email  text not null,
  portal_email text not null,
  tile_order   text[] not null default '{}',
  hidden       text[] not null default '{}',
  updated_at   timestamptz default now()
);
create unique index if not exists portal_prefs_email on portal_prefs (lower(portal_email));

alter table portal_prefs enable row level security;
drop policy if exists ppref_client_all on portal_prefs;
create policy ppref_client_all on portal_prefs for all to authenticated
  using (lower(portal_email) = lower(auth.jwt() ->> 'email'))
  with check (lower(portal_email) = lower(auth.jwt() ->> 'email'));
grant select, insert, update, delete on portal_prefs to authenticated;
