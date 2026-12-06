-- Reference schema for NEW Supabase projects only.
-- DO NOT run this again if the budget_members and budget_state tables already exist.
-- Create accounts via Supabase Authentication and assign memberships separately.
create table public.budget_members (
  user_id uuid primary key references auth.users(id) on delete cascade,
  household_id uuid not null,
  role text not null check (role in ('admin', 'viewer'))
);
create table public.budget_state (
  household_id uuid primary key,
  payload jsonb not null default '{}'::jsonb,
  revision integer not null default 0
);
alter table public.budget_members enable row level security;
alter table public.budget_state enable row level security;
revoke all on public.budget_members, public.budget_state from anon, authenticated;
grant select on public.budget_members to authenticated;
grant select on public.budget_state to authenticated;
grant update(payload, revision) on public.budget_state to authenticated;
create policy own_membership on public.budget_members for select to authenticated
  using (user_id = auth.uid());
create policy household_read on public.budget_state for select to authenticated
  using (exists(select 1 from public.budget_members m
    where m.user_id = auth.uid() and m.household_id = budget_state.household_id));
create policy admin_write on public.budget_state for update to authenticated
  using (exists(select 1 from public.budget_members m
    where m.user_id = auth.uid() and m.household_id = budget_state.household_id and m.role = 'admin'))
  with check (exists(select 1 from public.budget_members m
    where m.user_id = auth.uid() and m.household_id = budget_state.household_id and m.role = 'admin'));
