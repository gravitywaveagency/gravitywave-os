-- ============================================================
-- Gravity Wave OS — Esquema inicial (Fase 2.0)
-- Pegar completo en Supabase → SQL Editor → Run
-- Seguro de correr varias veces (usa "if not exists" / "drop policy if exists")
-- ============================================================

-- ---------- LEADS (del checkup y formulario de la web) ----------
create table if not exists public.leads (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz default now(),
  nombre text, negocio text, email text, telefono text, industria text,
  necesidad text, cuando_empezar text, reto text,
  origen text,                         -- 'checkup' | 'brief'
  gravity_score int,
  gravity_dims jsonb,
  gravity_respuestas jsonb,
  estado text default 'nuevo'          -- nuevo | contactado | convertido | descartado
);

-- ---------- CLIENTES (prospectos y clientes) ----------
create table if not exists public.clients (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz default now(),
  nombre text not null,
  email text, telefono text, industria text,
  estado text default 'prospecto',     -- prospecto | activo | pausado | archivado
  paquete text,
  mrr numeric default 0,
  termino_contrato text,
  deposito numeric default 0,
  fecha_inicio date, fecha_fin date, dia_pago int,
  drive_link text, notas text,
  archived boolean default false,
  lead_id uuid references public.leads(id) on delete set null
);

-- ---------- DIAGNÓSTICOS GRAVITY SCORE (historial con línea base) ----------
create table if not exists public.gravity_diagnoses (
  id uuid primary key default gen_random_uuid(),
  client_id uuid references public.clients(id) on delete cascade,
  fecha date default current_date,
  respuestas jsonb, dims jsonb,
  score int, nivel text, fuerza_debil text,
  created_at timestamptz default now()
);

-- ---------- KPIs DEL ONBOARDING (90 días, por cliente) ----------
create table if not exists public.client_kpis (
  id uuid primary key default gen_random_uuid(),
  client_id uuid references public.clients(id) on delete cascade,
  nombre text, linea_base text, meta text, actual text
);

-- ---------- REPORTES MENSUALES ----------
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  client_id uuid references public.clients(id) on delete cascade,
  mes text, resumen text,
  metricas jsonb, logros jsonb, proximos_pasos jsonb, notas text,
  created_at timestamptz default now()
);

-- ---------- GASTOS ----------
create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  descripcion text, monto numeric default 0, categoria text,
  fecha_inicio date, fecha_fin date,
  created_at timestamptz default now()
);

-- ---------- BITÁCORA / ACTIVIDAD POR CLIENTE ----------
create table if not exists public.activity (
  id uuid primary key default gen_random_uuid(),
  client_id uuid references public.clients(id) on delete cascade,
  tipo text, texto text,
  ts timestamptz default now()
);

-- ---------- PLAN DE CONTENIDO ----------
create table if not exists public.content (
  id uuid primary key default gen_random_uuid(),
  client_id uuid references public.clients(id) on delete set null,
  titulo text, plataforma text, formato text, estatus text,
  pilar text, caption text, hashtags text, cta text, estrategia text,
  fecha date, drive_link text,
  created_at timestamptz default now()
);

-- ---------- OBSERVATORIO ----------
create table if not exists public.research_projects (
  id uuid primary key default gen_random_uuid(),
  nombre text, tipo text, estado text, notas text,
  linked_client_id uuid references public.clients(id) on delete set null,
  fecha_inicio date,
  created_at timestamptz default now()
);
create table if not exists public.observations (
  id uuid primary key default gen_random_uuid(),
  project_id uuid references public.research_projects(id) on delete cascade,
  fecha date, contexto text, observacion text, sorpresa text,
  sistema text, pregunta text,
  created_at timestamptz default now()
);
create table if not exists public.patterns (
  id uuid primary key default gen_random_uuid(),
  project_id uuid references public.research_projects(id) on delete cascade,
  nombre text, descripcion text,
  created_at timestamptz default now()
);
create table if not exists public.hypotheses (
  id uuid primary key default gen_random_uuid(),
  project_id uuid references public.research_projects(id) on delete cascade,
  enunciado text, evidencia_favor jsonb, evidencia_contra jsonb, estado text,
  created_at timestamptz default now()
);
create table if not exists public.experiments (
  id uuid primary key default gen_random_uuid(),
  project_id uuid references public.research_projects(id) on delete cascade,
  hypothesis_id uuid references public.hypotheses(id) on delete set null,
  nombre text, descripcion text, estado text, resultado text,
  created_at timestamptz default now()
);

-- ============================================================
-- SEGURIDAD (Row Level Security)
-- Modo single-user: tú (autenticada) puedes todo.
-- Los leads de la web (anon) solo pueden INSERTAR, nunca leer.
-- ============================================================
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
    execute format(
      'create policy "auth full access" on public.%I for all to authenticated using (true) with check (true);', t);
  end loop;
end $$;

-- Permitir que el formulario/checkup de la web (anónimo) inserte leads
drop policy if exists "anon can insert leads" on public.leads;
create policy "anon can insert leads" on public.leads
  for insert to anon with check (true);

-- ============================================================
-- Fin. Si no hay errores en rojo, la base quedó lista.
-- ============================================================
