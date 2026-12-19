-- ─────────────────────────────────────────────────────────────
-- GRAVITY WAVE OS · Portal de clientes — Fase 1 (Portal + login + áreas)
-- Ejecutar en Supabase → SQL Editor (una sola vez).
-- ─────────────────────────────────────────────────────────────

create table if not exists portal_access (
  id          uuid primary key default gen_random_uuid(),
  owner_email text not null,                 -- correo de la agencia (dueña del acceso)
  client_id   bigint,                        -- id del cliente en el OS (referencia lógica)
  client_name text,
  email       text not null,                 -- correo de login del cliente
  areas       text[] not null default '{}',  -- áreas habilitadas: finanzas, cartera, marketing, operaciones, otros
  area_notes  jsonb  not null default '{}',  -- contenido por área que ve el cliente
  active      boolean not null default true,
  created_at  timestamptz default now(),
  updated_at  timestamptz default now()
);

create unique index if not exists portal_access_email_owner
  on portal_access (lower(email), owner_email);

alter table portal_access enable row level security;

-- La agencia controla por completo SUS filas (las que creó con su correo)
drop policy if exists portal_agency_all on portal_access;
create policy portal_agency_all on portal_access
  for all to authenticated
  using      (owner_email = (auth.jwt() ->> 'email'))
  with check (owner_email = (auth.jwt() ->> 'email'));

-- El cliente SOLO puede leer su propia fila, y solo si está activa
drop policy if exists portal_client_read on portal_access;
create policy portal_client_read on portal_access
  for select to authenticated
  using (active = true and lower(email) = lower(auth.jwt() ->> 'email'));

grant select, insert, update, delete on portal_access to authenticated;

-- ─────────────────────────────────────────────────────────────
-- NOTA (corregida el 19-dic-2026): en Supabase → Authentication →
-- Providers → Email deja activados "Enable Email provider" y
-- "Confirm email". NO desactives "Confirm email": el acceso del
-- cliente se basa en su correo, y sin confirmación alguien podría
-- registrarse con el correo de un cliente y ver su portal.
-- Si el correo de confirmación no llega, la solución es un SMTP
-- propio (Authentication → SMTP Settings) y la Site URL correcta.
-- ─────────────────────────────────────────────────────────────
