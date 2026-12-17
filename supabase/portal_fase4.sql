-- ─────────────────────────────────────────────────────────────
-- GRAVITY WAVE OS · Portal de clientes — Fase 4 (datos por área)
-- Guarda un "snapshot" de lo que la agencia publica a cada cliente
-- (Plan de Contenido, estrategia, ads, etc.). Ejecutar una vez.
-- ─────────────────────────────────────────────────────────────

alter table portal_access
  add column if not exists area_data jsonb not null default '{}';

-- (Las políticas RLS de portal_access de la Fase 1 ya cubren esta columna:
--  el cliente lee su propia fila; la agencia controla las suyas.)
