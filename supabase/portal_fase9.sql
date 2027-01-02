-- ─────────────────────────────────────────────────────────────
-- GRAVITY WAVE OS · Portal — Fase 9 (Bitácora de Sesión y tipos de producto)
-- Cada visita guarda sus pasos con el tiempo, las medidas de peines y cuchillas,
-- las fotos (solo el enlace de Drive, nunca la foto) y los productos que se usaron.
-- Ejecutar una vez. No borra datos. Se puede correr otra vez sin problema.
-- Si más adelante se corre seguridad_fase8.sql, vuelve a correr este archivo.
-- ─────────────────────────────────────────────────────────────

-- 1) Mi Inventario: cómo se gasta cada producto
--    unidad      → se resta por unidad (toallitas, bolsas)
--    medida      → se resta por onzas; tamano = onzas que trae cada unidad (botella de 16 oz)
--    herramienta → no se gasta (tijeras, peines, cuchillas); medida = número o largo (#4F, 1/2 in)
alter table public.portal_inventario add column if not exists tipo   text not null default 'unidad';
alter table public.portal_inventario add column if not exists tamano numeric;
alter table public.portal_inventario add column if not exists medida text;
alter table public.portal_inventario drop constraint if exists portal_inventario_tipo_ok;
alter table public.portal_inventario add constraint portal_inventario_tipo_ok
  check (tipo in ('unidad', 'medida', 'herramienta') and (tamano is null or tamano > 0));

-- Las onzas se guardan como parte de una botella (1 oz de 16 = 0.0625): que la cantidad acepte decimales.
do $$ begin
  alter table public.portal_inventario_movs alter column cantidad type numeric using cantidad::numeric;
exception when others then raise notice 'La cantidad se queda como está: %', sqlerrm;
end $$;

-- 2) Dirección del programa que guarda las fotos en el Drive del cliente
alter table public.portal_prefs add column if not exists fotos_url text;

-- 3) Bitácora de Sesión: una fila por visita
create table if not exists public.portal_sesiones (
  id           uuid primary key default gen_random_uuid(),
  owner_email  text not null,                  -- agencia (para tabular)
  client_id    bigint,
  portal_email text not null,                  -- dueño (el cliente)
  cita_id      uuid references public.portal_appointments(id) on delete set null,
  cliente_id   text,                           -- ficha de Mis Clientes
  fecha        date not null,
  pasos        jsonb not null default '[]',    -- [{paso, mascota, min, inicio, fin}]
  mascotas     jsonb not null default '[]',    -- [{nombre, medidas:[{zona, item, herramienta, medida}], fotos:{antes:[{id,url}], despues:[…]}}]
  productos    jsonb not null default '[]',    -- [{item, nombre, tipo, cantidad, onzas}]
  created_at   timestamptz default now(),
  updated_at   timestamptz default now()
);
create unique index if not exists portal_sesiones_cita  on public.portal_sesiones (cita_id);
create index        if not exists portal_sesiones_dueno on public.portal_sesiones (lower(portal_email), fecha);
create index        if not exists portal_sesiones_owner on public.portal_sesiones (owner_email, fecha);
alter table public.portal_sesiones enable row level security;

-- Permisos: el cliente maneja su bitácora; la agencia solo la lee.
-- Usa las reglas de seguridad de la fase 8 si ya están en la base.
do $$
begin
  execute 'drop policy if exists ps_client_all on public.portal_sesiones';
  execute 'drop policy if exists ps_agency_read on public.portal_sesiones';
  if to_regprocedure('gw_private.portal_client_ok(text,bigint)') is not null
     and to_regprocedure('gw_private.portal_owner_ok(text)') is not null
     and to_regprocedure('gw_private.is_agency()') is not null then
    execute $p$create policy ps_client_all on public.portal_sesiones for all to authenticated
      using      (lower(portal_email) = lower((select auth.jwt() ->> 'email')) and gw_private.portal_owner_ok(owner_email))
      with check (lower(portal_email) = lower((select auth.jwt() ->> 'email')) and gw_private.portal_client_ok(owner_email, client_id))$p$;
    execute $p$create policy ps_agency_read on public.portal_sesiones for select to authenticated
      using (owner_email = (select auth.jwt() ->> 'email') and (select gw_private.is_agency()))$p$;
  else
    execute $p$create policy ps_client_all on public.portal_sesiones for all to authenticated
      using      (lower(portal_email) = lower(auth.jwt() ->> 'email'))
      with check (lower(portal_email) = lower(auth.jwt() ->> 'email'))$p$;
    execute $p$create policy ps_agency_read on public.portal_sesiones for select to authenticated
      using (owner_email = (auth.jwt() ->> 'email'))$p$;
  end if;
end $$;

grant select, insert, update, delete on public.portal_sesiones to authenticated;

-- Para revisar que quedó: debe salir 'listo'.
select 'listo' as fase9
where exists (select 1 from information_schema.columns where table_name = 'portal_inventario' and column_name = 'tipo')
  and exists (select 1 from information_schema.columns where table_name = 'portal_prefs' and column_name = 'fotos_url')
  and to_regclass('public.portal_sesiones') is not null;
