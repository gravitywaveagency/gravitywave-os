-- ============================================================
-- Gravity Wave OS — Permisos de acceso (Fase 2.0b)
-- Corre esto DESPUÉS del schema.sql, en Supabase → SQL Editor → Run.
-- Da acceso a los roles de la API. La seguridad real la sigue poniendo RLS.
-- ============================================================

grant usage on schema public to anon, authenticated;

-- Tú (autenticada): acceso completo a nivel de tabla (RLS filtra las filas)
grant all privileges on all tables in schema public to authenticated;
grant all privileges on all sequences in schema public to authenticated;

-- La web (anónimo): SOLO puede insertar leads
grant insert on public.leads to anon;

-- Para que las TABLAS FUTURAS hereden estos permisos automáticamente
alter default privileges in schema public grant all on tables to authenticated;
alter default privileges in schema public grant all on sequences to authenticated;
