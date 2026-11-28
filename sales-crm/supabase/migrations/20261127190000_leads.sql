-- Commercial leads (pipeline / table / dashboard). Tenant-scoped via workspace_id.

create type public.lead_type as enum ('merchant', 'client');
create type public.lead_stage as enum (
  'new',
  'contacted',
  'qualified',
  'negotiation',
  'won',
  'lost'
);
create type public.storefront_status as enum ('online', 'offline');

create table public.leads (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces (id) on delete cascade,
  name text not null check (char_length(trim(name)) >= 1),
  company text not null default '',
  city text not null default '',
  type public.lead_type not null default 'merchant',
  stage public.lead_stage not null default 'new',
  amount numeric(12, 2) not null default 0 check (amount >= 0),
  owner text not null default 'Non assigné',
  instagram text,
  email text,
  phone text,
  trade text,
  priority smallint check (priority is null or priority between 1 and 4),
  yuztoo_storefront boolean,
  storefront_status public.storefront_status,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index leads_workspace_id_idx on public.leads (workspace_id);
create index leads_workspace_updated_at_idx
  on public.leads (workspace_id, updated_at desc);
create index leads_workspace_stage_idx on public.leads (workspace_id, stage);
create index leads_workspace_type_idx on public.leads (workspace_id, type);

create or replace function private.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists leads_set_updated_at on public.leads;
create trigger leads_set_updated_at
  before update on public.leads
  for each row
  execute function private.set_updated_at();

alter table public.leads enable row level security;

create policy leads_select on public.leads
  for select to authenticated
  using (private.is_workspace_member(workspace_id));

create policy leads_insert on public.leads
  for insert to authenticated
  with check (
    exists (
      select 1
      from public.workspace_members m
      where m.workspace_id = leads.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  );

create policy leads_update on public.leads
  for update to authenticated
  using (
    exists (
      select 1
      from public.workspace_members m
      where m.workspace_id = leads.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  )
  with check (
    exists (
      select 1
      from public.workspace_members m
      where m.workspace_id = leads.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  );

create policy leads_delete on public.leads
  for delete to authenticated
  using (
    exists (
      select 1
      from public.workspace_members m
      where m.workspace_id = leads.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  );
