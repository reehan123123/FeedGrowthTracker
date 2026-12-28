create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  is_super_admin boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.babies (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (length(trim(name)) between 1 and 80),
  date_of_birth date not null,
  sex text not null check (sex in ('girl', 'boy', 'unspecified')),
  birth_weight_kg numeric(7,3) check (birth_weight_kg is null or birth_weight_kg > 0),
  birth_length_cm numeric(7,2) check (birth_length_cm is null or birth_length_cm > 0),
  archived_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.feeding_sessions (
  id uuid primary key default gen_random_uuid(),
  baby_id uuid not null references public.babies(id) on delete cascade,
  created_by uuid not null references auth.users(id) on delete restrict,
  method text not null check (method in ('breast', 'formula')),
  started_at timestamptz not null,
  ended_at timestamptz,
  duration_seconds integer check (duration_seconds is null or duration_seconds >= 0),
  target_seconds integer not null default 600 check (target_seconds > 0),
  extension_seconds integer not null default 0 check (extension_seconds >= 0),
  breast_side text check (breast_side is null or breast_side in ('left', 'right', 'both')),
  formula_amount_ml numeric(8,2) check (formula_amount_ml is null or formula_amount_ml > 0),
  notes text,
  idempotency_key uuid not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint feeding_lifecycle_check check (ended_at is null or ended_at > started_at),
  constraint feeding_duration_check check (
    ended_at is null or duration_seconds is not null
  ),
  constraint feeding_method_fields_check check (
    (method = 'breast' and breast_side is not null and formula_amount_ml is null)
    or (method = 'formula' and breast_side is null and formula_amount_ml is not null)
  )
);

create unique index if not exists feeding_idempotency_scope
  on public.feeding_sessions (created_by, baby_id, idempotency_key);

create unique index if not exists one_active_feed_per_baby
  on public.feeding_sessions (baby_id)
  where ended_at is null;

create table if not exists public.baby_measurements (
  id uuid primary key default gen_random_uuid(),
  baby_id uuid not null references public.babies(id) on delete cascade,
  created_by uuid not null references auth.users(id) on delete restrict,
  measured_at timestamptz not null default now(),
  weight_kg numeric(7,3) check (weight_kg is null or weight_kg > 0),
  length_cm numeric(7,2) check (length_cm is null or length_cm > 0),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint measurement_value_check check (weight_kg is not null or length_cm is not null)
);

create table if not exists public.audit_events (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references auth.users(id) on delete set null,
  entity_type text not null,
  entity_id uuid,
  action text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists babies_owner_idx on public.babies(owner_id, archived_at);
create index if not exists feeds_baby_started_idx on public.feeding_sessions(baby_id, started_at desc);
create index if not exists measurements_baby_measured_idx on public.baby_measurements(baby_id, measured_at desc);
create index if not exists audit_actor_created_idx on public.audit_events(actor_id, created_at desc);

create or replace function public.is_super_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and is_super_admin = true
  );
$$;

revoke all on function public.is_super_admin() from public;
grant execute on function public.is_super_admin() to authenticated;

alter table public.profiles enable row level security;
alter table public.babies enable row level security;
alter table public.feeding_sessions enable row level security;
alter table public.baby_measurements enable row level security;
alter table public.audit_events enable row level security;

drop policy if exists profiles_self_read on public.profiles;
create policy profiles_self_read on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_super_admin());

drop policy if exists profiles_self_update on public.profiles;
create policy profiles_self_update on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists babies_owner_read on public.babies;
create policy babies_owner_read on public.babies for select to authenticated
  using (owner_id = auth.uid() or public.is_super_admin());

drop policy if exists babies_owner_insert on public.babies;
create policy babies_owner_insert on public.babies for insert to authenticated
  with check (owner_id = auth.uid());

drop policy if exists babies_owner_update on public.babies;
create policy babies_owner_update on public.babies for update to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());

drop policy if exists feeds_access on public.feeding_sessions;
create policy feeds_access on public.feeding_sessions for select to authenticated
  using (
    public.is_super_admin()
    or exists (select 1 from public.babies b where b.id = baby_id and b.owner_id = auth.uid())
  );

drop policy if exists feeds_insert on public.feeding_sessions;
create policy feeds_insert on public.feeding_sessions for insert to authenticated
  with check (
    created_by = auth.uid()
    and exists (select 1 from public.babies b where b.id = baby_id and b.owner_id = auth.uid())
  );

drop policy if exists feeds_update on public.feeding_sessions;
create policy feeds_update on public.feeding_sessions for update to authenticated
  using (created_by = auth.uid()) with check (created_by = auth.uid());

drop policy if exists measurements_access on public.baby_measurements;
create policy measurements_access on public.baby_measurements for select to authenticated
  using (
    public.is_super_admin()
    or exists (select 1 from public.babies b where b.id = baby_id and b.owner_id = auth.uid())
  );

drop policy if exists measurements_insert on public.baby_measurements;
create policy measurements_insert on public.baby_measurements for insert to authenticated
  with check (
    created_by = auth.uid()
    and exists (select 1 from public.babies b where b.id = baby_id and b.owner_id = auth.uid())
  );

drop policy if exists measurements_update on public.baby_measurements;
create policy measurements_update on public.baby_measurements for update to authenticated
  using (created_by = auth.uid()) with check (created_by = auth.uid());

drop policy if exists audit_admin_read on public.audit_events;
create policy audit_admin_read on public.audit_events for select to authenticated
  using (public.is_super_admin());

drop policy if exists audit_insert on public.audit_events;
create policy audit_insert on public.audit_events for insert to authenticated
  with check (actor_id = auth.uid());

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id) values (new.id) on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
