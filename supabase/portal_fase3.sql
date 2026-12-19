-- ─────────────────────────────────────────────────────────────
-- GRAVITY WAVE OS · Portal de clientes — Fase 3 (Citas / calendario del cliente)
-- El cliente maneja su propia agenda; la agencia solo la tabula. Ejecutar una vez.
-- ─────────────────────────────────────────────────────────────

create table if not exists portal_appointments (
  id            uuid primary key default gen_random_uuid(),
  owner_email   text not null,                 -- agencia (para tabular)
  client_id     bigint,
  client_name   text,
  portal_email  text not null,                 -- dueño de la cita (el cliente)
  title         text not null,
  start_at      timestamptz not null,
  duration_min  integer default 30,
  notes         text,
  status        text not null default 'confirmada',  -- confirmada | pendiente | cancelada
  created_at    timestamptz default now()
);

create index if not exists portal_appt_owner_idx  on portal_appointments (owner_email, start_at);
create index if not exists portal_appt_client_idx on portal_appointments (lower(portal_email), start_at);

alter table portal_appointments enable row level security;

-- El cliente maneja SU propia agenda (crear, ver, editar, borrar)
drop policy if exists portal_appt_client_all on portal_appointments;
create policy portal_appt_client_all on portal_appointments
  for all to authenticated
  using      (lower(portal_email) = lower(auth.jwt() ->> 'email'))
  with check (lower(portal_email) = lower(auth.jwt() ->> 'email'));

-- La agencia solo LEE (para tabular, sin editar la agenda del cliente)
drop policy if exists portal_appt_agency_read on portal_appointments;
create policy portal_appt_agency_read on portal_appointments
  for select to authenticated
  using (owner_email = (auth.jwt() ->> 'email'));

grant select, insert, update, delete on portal_appointments to authenticated;
