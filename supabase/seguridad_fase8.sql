-- ─────────────────────────────────────────────────────────────
-- GRAVITY WAVE OS · Seguridad — Fase 8 (cerrar permisos)
-- Supabase → SQL Editor → pegar completo → Run. Seguro de correr varias veces.
--
--   ANTES DE CORRERLO: en la línea que dice  PON_AQUI_TU_CORREO  (sección 1)
--   escribe el correo con el que entras al OS. Es lo único que se cambia.
--
-- Qué hace:
--  1. Registra la cuenta de la agencia (la del correo que escribas).
--  2. Solo esa cuenta puede leer y cambiar los leads y las tablas internas.
--     La web sigue pudiendo ENVIAR leads nuevos, nunca leerlos.
--  3. Solo la agencia puede dar accesos al portal y escribir como agencia.
--     Los accesos que no haya creado la agencia dejan de valer.
--  4. Un cliente solo ve y escribe en su portal (mensajes, citas, cartera,
--     costos, aprobaciones y preferencias) mientras tenga un acceso ACTIVO de la agencia.
--  5. Quita permisos que la seguridad por filas (RLS) no cubre y que nadie usa,
--     y hace que las tablas futuras no hereden permisos solas.
--  Al final muestra un resumen. Si algo no cuadra, NO se cambia nada (todo va en una
--  sola transacción) y aparece un mensaje en rojo: en ese caso, avísale a Claude.
--  IMPORTANTE: no desactives "Confirm email" en Authentication; este diseño cuenta con eso.
-- ─────────────────────────────────────────────────────────────

begin;

-- Esquema privado: no se publica en la API, así sus tablas y funciones no son accesibles desde fuera.
create schema if not exists gw_private;
revoke all on schema gw_private from public, anon;
grant usage on schema gw_private to authenticated;   -- necesario para que las políticas usen sus funciones

-- ---------- 1) Cuenta de la agencia ----------
create table if not exists gw_private.agency_members (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  email      text,
  created_at timestamptz default now()
);
alter table gw_private.agency_members enable row level security;
revoke all on gw_private.agency_members from public, anon, authenticated;

do $$
declare
  v_email text := 'PON_AQUI_TU_CORREO';   -- ← escribe aquí el correo con el que entras al OS
begin
  v_email := lower(trim(v_email));
  if v_email = lower('PON_AQUI_TU_CORREO') or position('@' in v_email) = 0 then
    raise exception 'Falta tu correo: cambia PON_AQUI_TU_CORREO (sección 1) por el correo con el que entras al OS. No se cambió nada.';
  end if;
  insert into gw_private.agency_members (user_id, email)
  select u.id, u.email from auth.users u
  where lower(u.email) = v_email and u.email_confirmed_at is not null
  on conflict (user_id) do nothing;
  if not exists (select 1 from gw_private.agency_members m join auth.users u on u.id = m.user_id where lower(u.email) = v_email) then
    raise exception 'No encontré una cuenta confirmada con el correo %. Revisa que sea el mismo con el que entras al OS. No se cambió nada.', v_email;
  end if;
  -- La agencia es SOLO esta cuenta: si antes se corrió con otro correo, esa otra cuenta deja de ser agencia.
  delete from gw_private.agency_members m
  using auth.users u
  where u.id = m.user_id and lower(u.email) <> v_email;
end $$;

-- ---------- Funciones de apoyo (privadas; corren con permisos del dueño y solo responden sobre quien pregunta) ----------
-- ¿Quien consulta es la agencia?
create or replace function gw_private.is_agency() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from gw_private.agency_members m where m.user_id = auth.uid());
$$;
-- ¿Este correo es de la agencia?
create or replace function gw_private.is_agency_email(p_email text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from gw_private.agency_members m join auth.users u on u.id = m.user_id
                 where lower(u.email) = lower(p_email));
$$;
-- ¿Quien consulta tiene un acceso ACTIVO que le dio la agencia p_owner?
create or replace function gw_private.portal_owner_ok(p_owner text) returns boolean
language sql stable security definer set search_path = '' as $$
  select gw_private.is_agency_email(p_owner) and exists (
    select 1 from public.portal_access a
    where a.active
      and lower(a.email) = lower(auth.jwt() ->> 'email')
      and lower(a.owner_email) = lower(p_owner));
$$;
-- ...y además para ese mismo cliente (client_id exacto, también si es nulo)
create or replace function gw_private.portal_client_ok(p_owner text, p_client bigint) returns boolean
language sql stable security definer set search_path = '' as $$
  select gw_private.is_agency_email(p_owner) and exists (
    select 1 from public.portal_access a
    where a.active
      and lower(a.email) = lower(auth.jwt() ->> 'email')
      and lower(a.owner_email) = lower(p_owner)
      and a.client_id is not distinct from p_client);
$$;
revoke all on function gw_private.is_agency(), gw_private.is_agency_email(text),
                       gw_private.portal_owner_ok(text), gw_private.portal_client_ok(text, bigint) from public, anon;
grant execute on function gw_private.is_agency(), gw_private.is_agency_email(text),
                          gw_private.portal_owner_ok(text), gw_private.portal_client_ok(text, bigint) to authenticated;

-- ---------- 2) Leads y tablas internas: solo la agencia ----------
do $$
declare t text;
begin
  foreach t in array array[
    'leads','clients','gravity_diagnoses','client_kpis','reports',
    'expenses','activity','content','research_projects','observations',
    'patterns','hypotheses','experiments'
  ]
  loop
    execute format('alter table public.%I enable row level security;', t);
    execute format('drop policy if exists "auth full access" on public.%I;', t);
    execute format('drop policy if exists "agency full access" on public.%I;', t);
    execute format(
      'create policy "agency full access" on public.%I for all to authenticated using ((select gw_private.is_agency())) with check ((select gw_private.is_agency()));', t);
  end loop;
end $$;
-- (Se mantiene "anon can insert leads": la web puede enviar leads nuevos, nunca leerlos.)

-- ---------- 3) Accesos del portal ----------
drop policy if exists portal_agency_all on public.portal_access;
create policy portal_agency_all on public.portal_access
  for all to authenticated
  using      (owner_email = (select auth.jwt() ->> 'email') and (select gw_private.is_agency()))
  with check (owner_email = (select auth.jwt() ->> 'email') and (select gw_private.is_agency()));
-- El cliente solo ve su fila activa, y solo si la creó la agencia (las demás dejan de valer).
drop policy if exists portal_client_read on public.portal_access;
create policy portal_client_read on public.portal_access
  for select to authenticated
  using (active = true
         and lower(email) = lower((select auth.jwt() ->> 'email'))
         and gw_private.is_agency_email(owner_email));

-- ---------- 4) Mensajes ----------
drop policy if exists portal_msg_agency_all on public.portal_messages;
create policy portal_msg_agency_all on public.portal_messages
  for all to authenticated
  using      (owner_email = (select auth.jwt() ->> 'email') and (select gw_private.is_agency()))
  with check (owner_email = (select auth.jwt() ->> 'email') and (select gw_private.is_agency()));
drop policy if exists portal_msg_client_read on public.portal_messages;
create policy portal_msg_client_read on public.portal_messages
  for select to authenticated
  using (lower(portal_email) = lower((select auth.jwt() ->> 'email')) and gw_private.portal_owner_ok(owner_email));
drop policy if exists portal_msg_client_insert on public.portal_messages;
create policy portal_msg_client_insert on public.portal_messages
  for insert to authenticated
  with check (sender = 'client'
              and coalesce(read_by_agency, false) = false
              and lower(portal_email) = lower((select auth.jwt() ->> 'email'))
              and gw_private.portal_client_ok(owner_email, client_id));

-- ---------- 5) Citas ----------
drop policy if exists portal_appt_client_all on public.portal_appointments;
create policy portal_appt_client_all on public.portal_appointments
  for all to authenticated
  using      (lower(portal_email) = lower((select auth.jwt() ->> 'email')) and gw_private.portal_owner_ok(owner_email))
  with check (lower(portal_email) = lower((select auth.jwt() ->> 'email')) and gw_private.portal_client_ok(owner_email, client_id));
drop policy if exists portal_appt_agency_read on public.portal_appointments;
create policy portal_appt_agency_read on public.portal_appointments
  for select to authenticated
  using (owner_email = (select auth.jwt() ->> 'email') and (select gw_private.is_agency()));

-- ---------- 6) Cartera, costos y aprobaciones del cliente ----------
drop policy if exists pp_client_all on public.portal_portfolio;
create policy pp_client_all on public.portal_portfolio for all to authenticated
  using      (lower(portal_email) = lower((select auth.jwt() ->> 'email')) and gw_private.portal_owner_ok(owner_email))
  with check (lower(portal_email) = lower((select auth.jwt() ->> 'email')) and gw_private.portal_client_ok(owner_email, agency_client_id));
drop policy if exists pp_agency_read on public.portal_portfolio;
create policy pp_agency_read on public.portal_portfolio for select to authenticated
  using (owner_email = (select auth.jwt() ->> 'email') and (select gw_private.is_agency()));

drop policy if exists pc_client_all on public.portal_costs;
create policy pc_client_all on public.portal_costs for all to authenticated
  using      (lower(portal_email) = lower((select auth.jwt() ->> 'email')) and gw_private.portal_owner_ok(owner_email))
  with check (lower(portal_email) = lower((select auth.jwt() ->> 'email')) and gw_private.portal_client_ok(owner_email, agency_client_id));
drop policy if exists pc_agency_read on public.portal_costs;
create policy pc_agency_read on public.portal_costs for select to authenticated
  using (owner_email = (select auth.jwt() ->> 'email') and (select gw_private.is_agency()));

drop policy if exists pa_client_all on public.portal_approvals;
create policy pa_client_all on public.portal_approvals for all to authenticated
  using      (lower(portal_email) = lower((select auth.jwt() ->> 'email')) and gw_private.portal_owner_ok(owner_email))
  with check (lower(portal_email) = lower((select auth.jwt() ->> 'email')) and gw_private.portal_client_ok(owner_email, agency_client_id));
drop policy if exists pa_agency_read on public.portal_approvals;
create policy pa_agency_read on public.portal_approvals for select to authenticated
  using (owner_email = (select auth.jwt() ->> 'email') and (select gw_private.is_agency()));

-- ---------- 7) Preferencias del portal ----------
drop policy if exists ppref_client_all on public.portal_prefs;
create policy ppref_client_all on public.portal_prefs for all to authenticated
  using      (lower(portal_email) = lower((select auth.jwt() ->> 'email')) and gw_private.portal_owner_ok(owner_email))
  with check (lower(portal_email) = lower((select auth.jwt() ->> 'email')) and gw_private.portal_owner_ok(owner_email));

-- ---------- 8) Permisos que RLS no cubre, y tablas futuras ----------
-- La web anónima solo necesita ENVIAR leads.
revoke all on all tables in schema public from anon;
revoke all on all sequences in schema public from anon;
grant insert on public.leads to anon;
-- TRUNCATE (vaciar una tabla entera), TRIGGER y REFERENCES no pasan por RLS y la app no los usa.
revoke truncate, trigger, references on all tables in schema public from authenticated;
-- Lo que se cree en el futuro no hereda permisos solo: cada fase los da explícitamente.
-- (Supabase guarda otra regla igual para objetos creados por supabase_admin; esa solo la cambia Supabase.
--  Por eso cada fase nueva debe activar RLS y dar sus permisos a mano, como hacen las fases del portal.)
alter default privileges for role postgres in schema public revoke all on tables    from anon, authenticated;
alter default privileges for role postgres in schema public revoke all on sequences from anon, authenticated;
alter default privileges for role postgres in schema public revoke all on functions from anon, authenticated;
-- Postgres da EXECUTE a todos (PUBLIC) en cada función nueva; esa regla es global y se quita aquí.
alter default privileges for role postgres revoke execute on functions from public;

commit;

-- ---------- Resumen (lo normal: tu correo y ceros; si algo sale distinto de 0, avísale a Claude) ----------
select 'Cuenta de la agencia' as "Revisión", string_agg(email, ', ') as "Resultado" from gw_private.agency_members
union all
select 'Accesos del portal que NO creó la agencia (ya no valen)', count(*)::text
  from public.portal_access a where not gw_private.is_agency_email(a.owner_email)
union all
select 'Citas, cartera, costos o aprobaciones de correos sin acceso de la agencia', (
  (select count(*) from public.portal_appointments x where not exists (select 1 from public.portal_access a where lower(a.email) = lower(x.portal_email) and gw_private.is_agency_email(a.owner_email)))
+ (select count(*) from public.portal_portfolio    x where not exists (select 1 from public.portal_access a where lower(a.email) = lower(x.portal_email) and gw_private.is_agency_email(a.owner_email)))
+ (select count(*) from public.portal_costs        x where not exists (select 1 from public.portal_access a where lower(a.email) = lower(x.portal_email) and gw_private.is_agency_email(a.owner_email)))
+ (select count(*) from public.portal_approvals    x where not exists (select 1 from public.portal_access a where lower(a.email) = lower(x.portal_email) and gw_private.is_agency_email(a.owner_email)))
)::text
union all
select 'Mensajes de clientes sin acceso de la agencia', count(*)::text
  from public.portal_messages x
  where x.sender = 'client'
    and not exists (select 1 from public.portal_access a where lower(a.email) = lower(x.portal_email) and gw_private.is_agency_email(a.owner_email))
union all
select 'Cuentas registradas que no son la agencia ni tienen acceso (revisar en Authentication → Users)', count(*)::text
  from auth.users u
  where not exists (select 1 from gw_private.agency_members m where m.user_id = u.id)
    and not exists (select 1 from public.portal_access a where lower(a.email) = lower(u.email) and gw_private.is_agency_email(a.owner_email));
