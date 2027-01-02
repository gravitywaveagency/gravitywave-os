-- ─────────────────────────────────────────────────────────────
-- GRAVITY WAVE OS · Portal — Fase 5 (Cartera del cliente + Operacional)
-- El cliente gestiona su propia cartera y costos; la agencia solo tabula.
-- Ejecutar una vez.
-- ─────────────────────────────────────────────────────────────

-- Cartera de clientes DEL cliente (sus propios clientes)
create table if not exists portal_portfolio (
  id               uuid primary key default gen_random_uuid(),
  owner_email      text not null,            -- agencia (para tabular)
  agency_client_id bigint,                   -- id del cliente en el OS
  portal_email     text not null,            -- dueño (el cliente)
  name             text not null,
  service          text,
  cost             numeric default 0,
  recurrence       text default 'mensual',   -- mensual | unico
  contact_email    text,
  contact_phone    text,
  status           text default 'activo',    -- activo | prospecto | pausado
  notes            text,
  created_at       timestamptz default now()
);
create index if not exists portal_portfolio_owner  on portal_portfolio (owner_email, agency_client_id);
create index if not exists portal_portfolio_client on portal_portfolio (lower(portal_email));
alter table portal_portfolio enable row level security;
drop policy if exists pp_client_all on portal_portfolio;
create policy pp_client_all on portal_portfolio for all to authenticated
  using (lower(portal_email) = lower(auth.jwt() ->> 'email'))
  with check (lower(portal_email) = lower(auth.jwt() ->> 'email'));
drop policy if exists pp_agency_read on portal_portfolio;
create policy pp_agency_read on portal_portfolio for select to authenticated
  using (owner_email = (auth.jwt() ->> 'email'));
grant select, insert, update, delete on portal_portfolio to authenticated;

-- Costos operativos DEL cliente
create table if not exists portal_costs (
  id               uuid primary key default gen_random_uuid(),
  owner_email      text not null,
  agency_client_id bigint,
  portal_email     text not null,
  concept          text not null,
  amount           numeric default 0,
  recurrence       text default 'mensual',   -- mensual | unico
  notes            text,
  created_at       timestamptz default now()
);
create index if not exists portal_costs_owner  on portal_costs (owner_email, agency_client_id);
create index if not exists portal_costs_client on portal_costs (lower(portal_email));
alter table portal_costs enable row level security;
drop policy if exists pc_client_all on portal_costs;
create policy pc_client_all on portal_costs for all to authenticated
  using (lower(portal_email) = lower(auth.jwt() ->> 'email'))
  with check (lower(portal_email) = lower(auth.jwt() ->> 'email'));
drop policy if exists pc_agency_read on portal_costs;
create policy pc_agency_read on portal_costs for select to authenticated
  using (owner_email = (auth.jwt() ->> 'email'));
grant select, insert, update, delete on portal_costs to authenticated;
