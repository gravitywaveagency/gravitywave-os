-- ─────────────────────────────────────────────────────────────
-- GRAVITY WAVE OS · Portal — Fase 6
-- (Citas: pago/estatus  +  Marketing: aprobación de contenido)
-- Ejecutar una vez.
-- ─────────────────────────────────────────────────────────────

-- Citas del cliente: más datos de negocio
alter table portal_appointments
  add column if not exists with_name      text,
  add column if not exists price          numeric,
  add column if not exists paid           boolean default false,
  add column if not exists payment_method text;
-- status (ya existe, texto): confirmada | cumplida | cancelada | pospuesta

-- Aprobación de contenido de marketing (el cliente aprueba / pide cambios)
create table if not exists portal_approvals (
  id               uuid primary key default gen_random_uuid(),
  owner_email      text not null,
  agency_client_id bigint,
  portal_email     text not null,
  content_id       bigint not null,          -- id de la pieza de contenido en el OS
  status           text not null default 'aprobado',  -- aprobado | cambios
  comment          text,
  updated_at       timestamptz default now()
);
create unique index if not exists portal_approvals_uq on portal_approvals (lower(portal_email), content_id);
create index if not exists portal_approvals_owner on portal_approvals (owner_email, agency_client_id);

alter table portal_approvals enable row level security;
drop policy if exists pa_client_all on portal_approvals;
create policy pa_client_all on portal_approvals for all to authenticated
  using (lower(portal_email) = lower(auth.jwt() ->> 'email'))
  with check (lower(portal_email) = lower(auth.jwt() ->> 'email'));
drop policy if exists pa_agency_read on portal_approvals;
create policy pa_agency_read on portal_approvals for select to authenticated
  using (owner_email = (auth.jwt() ->> 'email'));
grant select, insert, update, delete on portal_approvals to authenticated;
