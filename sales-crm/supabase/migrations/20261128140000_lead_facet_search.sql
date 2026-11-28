-- Efficient distinct facet typeahead for leads (trade / city / owner).

create or replace function public.search_lead_facet_values(
  p_workspace_id uuid,
  p_field text,
  p_query text default '',
  p_limit int default 25
)
returns table (value text)
language plpgsql
stable
security invoker
set search_path = public
as $$
declare
  v_limit int := greatest(1, least(coalesce(p_limit, 25), 50));
  v_q text := nullif(trim(coalesce(p_query, '')), '');
begin
  if p_field not in ('trade', 'city', 'owner') then
    raise exception 'invalid facet field';
  end if;

  if p_field = 'trade' then
    return query
    select distinct l.trade
    from public.leads l
    where l.workspace_id = p_workspace_id
      and l.trade is not null
      and length(trim(l.trade)) > 0
      and (v_q is null or l.trade ilike '%' || v_q || '%')
    order by 1
    limit v_limit;
  elsif p_field = 'city' then
    return query
    select distinct l.city
    from public.leads l
    where l.workspace_id = p_workspace_id
      and l.city is not null
      and length(trim(l.city)) > 0
      and l.city <> '—'
      and (v_q is null or l.city ilike '%' || v_q || '%')
    order by 1
    limit v_limit;
  else
    return query
    select distinct l.owner
    from public.leads l
    where l.workspace_id = p_workspace_id
      and l.owner is not null
      and length(trim(l.owner)) > 0
      and (v_q is null or l.owner ilike '%' || v_q || '%')
    order by 1
    limit v_limit;
  end if;
end;
$$;

revoke all on function public.search_lead_facet_values(uuid, text, text, int) from public;
grant execute on function public.search_lead_facet_values(uuid, text, text, int) to authenticated;
