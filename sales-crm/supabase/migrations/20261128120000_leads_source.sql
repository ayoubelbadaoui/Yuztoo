-- Lead origin channel (CRM create, website, inbox, prospection…).

create type public.lead_source as enum (
  'manual',
  'website',
  'inbound',
  'prospection',
  'referral',
  'salon',
  'social',
  'other'
);

alter table public.leads
  add column if not exists source public.lead_source not null default 'manual';

create index if not exists leads_workspace_source_idx
  on public.leads (workspace_id, source);

comment on column public.leads.source is
  'How the lead entered the CRM; default manual for in-app create.';
