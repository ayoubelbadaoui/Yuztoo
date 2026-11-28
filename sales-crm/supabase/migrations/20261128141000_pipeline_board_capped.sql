-- Cap kanban rows per stage + aggregate stage stats (no full-table egress).

create or replace function public.fetch_pipeline_board(
  p_workspace_id uuid,
  p_limit_per_stage int default 40
)
returns table (
  id uuid,
  workspace_id uuid,
  name text,
  company text,
  city text,
  type public.lead_type,
  stage public.lead_stage,
  amount numeric,
  owner text,
  trade text,
  instagram text,
  priority smallint,
  source public.lead_source,
  updated_at timestamptz
)
language sql
stable
security invoker
set search_path = public
as $$
  with ranked as (
    select
      l.id,
      l.workspace_id,
      l.name,
      l.company,
      l.city,
      l.type,
      l.stage,
      l.amount,
      l.owner,
      l.trade,
      l.instagram,
      l.priority,
      l.source,
      l.updated_at,
      row_number() over (
        partition by l.stage
        order by l.updated_at desc
      ) as rn
    from public.leads l
    where l.workspace_id = p_workspace_id
  )
  select
    ranked.id,
    ranked.workspace_id,
    ranked.name,
    ranked.company,
    ranked.city,
    ranked.type,
    ranked.stage,
    ranked.amount,
    ranked.owner,
    ranked.trade,
    ranked.instagram,
    ranked.priority,
    ranked.source,
    ranked.updated_at
  from ranked
  where ranked.rn <= greatest(1, least(coalesce(p_limit_per_stage, 40), 100));
$$;

create or replace function public.pipeline_stage_stats(
  p_workspace_id uuid
)
returns table (
  stage public.lead_stage,
  lead_count bigint,
  amount_total numeric
)
language sql
stable
security invoker
set search_path = public
as $$
  select
    l.stage,
    count(*)::bigint,
    coalesce(sum(l.amount), 0)::numeric
  from public.leads l
  where l.workspace_id = p_workspace_id
  group by l.stage;
$$;

revoke all on function public.fetch_pipeline_board(uuid, int) from public;
grant execute on function public.fetch_pipeline_board(uuid, int) to authenticated;

revoke all on function public.pipeline_stage_stats(uuid) from public;
grant execute on function public.pipeline_stage_stats(uuid) to authenticated;
