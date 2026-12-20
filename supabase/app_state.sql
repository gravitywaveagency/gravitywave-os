-- ============================================================
-- Gravity Wave OS — Tabla de sincronización (Fase 2.1)
-- Guarda el estado del OS por usuario (respaldo + multi-dispositivo).
-- Correr en Supabase → SQL Editor → Run.
-- ============================================================
create table if not exists public.app_state (
  user_id uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz default now()
);

alter table public.app_state enable row level security;

drop policy if exists "own state" on public.app_state;
create policy "own state" on public.app_state
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

grant all privileges on public.app_state to authenticated;
