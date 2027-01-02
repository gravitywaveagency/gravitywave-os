-- ─────────────────────────────────────────────────────────────
-- GRAVITY WAVE OS · Portal de clientes — Fase 2 (Mailbox)
-- Comunicación directa cliente ↔ agencia. Ejecutar una sola vez.
-- ─────────────────────────────────────────────────────────────

create table if not exists portal_messages (
  id              uuid primary key default gen_random_uuid(),
  owner_email     text not null,                 -- agencia dueña del hilo
  client_id       bigint,
  client_name     text,
  portal_email    text not null,                 -- correo de login del cliente
  sender          text not null check (sender in ('client','agency')),
  body            text not null,
  created_at      timestamptz default now(),
  read_by_agency  boolean not null default false
);

create index if not exists portal_messages_owner_idx on portal_messages (owner_email, client_id, created_at);
create index if not exists portal_messages_client_idx on portal_messages (lower(portal_email), created_at);

alter table portal_messages enable row level security;

-- La agencia: control total sobre los hilos de SUS clientes
drop policy if exists portal_msg_agency_all on portal_messages;
create policy portal_msg_agency_all on portal_messages
  for all to authenticated
  using      (owner_email = (auth.jwt() ->> 'email'))
  with check (owner_email = (auth.jwt() ->> 'email'));

-- El cliente: lee su propio hilo
drop policy if exists portal_msg_client_read on portal_messages;
create policy portal_msg_client_read on portal_messages
  for select to authenticated
  using (lower(portal_email) = lower(auth.jwt() ->> 'email'));

-- El cliente: solo puede enviar mensajes suyos (sender='client', su propio correo)
drop policy if exists portal_msg_client_insert on portal_messages;
create policy portal_msg_client_insert on portal_messages
  for insert to authenticated
  with check (sender = 'client' and lower(portal_email) = lower(auth.jwt() ->> 'email'));

grant select, insert, update, delete on portal_messages to authenticated;
