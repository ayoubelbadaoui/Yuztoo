-- Advisor: wrap auth.uid() in (select …) so RLS plans init once per query.
-- Also harden private.is_workspace_member the same way.

create or replace function private.is_workspace_member(p_workspace_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.workspace_members m
    where m.workspace_id = p_workspace_id
      and m.user_id = (select auth.uid())
  );
$$;

-- workspaces
drop policy if exists workspaces_update on public.workspaces;
create policy workspaces_update on public.workspaces
  for update to authenticated
  using (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = workspaces.id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  )
  with check (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = workspaces.id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  );

-- workspace_members
drop policy if exists workspace_members_insert on public.workspace_members;
create policy workspace_members_insert on public.workspace_members
  for insert to authenticated
  with check (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = workspace_members.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  );

drop policy if exists workspace_members_update on public.workspace_members;
create policy workspace_members_update on public.workspace_members
  for update to authenticated
  using (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = workspace_members.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  )
  with check (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = workspace_members.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  );

drop policy if exists workspace_members_delete on public.workspace_members;
create policy workspace_members_delete on public.workspace_members
  for delete to authenticated
  using (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = workspace_members.workspace_id
        and m.user_id = (select auth.uid())
        and m.role = 'owner'
    )
    and user_id <> (select auth.uid())
  );

-- marketing_channels
drop policy if exists marketing_channels_insert on public.marketing_channels;
create policy marketing_channels_insert on public.marketing_channels
  for insert to authenticated
  with check (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_channels.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  );

drop policy if exists marketing_channels_update on public.marketing_channels;
create policy marketing_channels_update on public.marketing_channels
  for update to authenticated
  using (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_channels.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  )
  with check (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_channels.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  );

-- marketing_media
drop policy if exists marketing_media_insert on public.marketing_media;
create policy marketing_media_insert on public.marketing_media
  for insert to authenticated
  with check (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_media.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  );

drop policy if exists marketing_media_delete on public.marketing_media;
create policy marketing_media_delete on public.marketing_media
  for delete to authenticated
  using (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_media.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  );

-- marketing_posts
drop policy if exists marketing_posts_insert on public.marketing_posts;
create policy marketing_posts_insert on public.marketing_posts
  for insert to authenticated
  with check (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_posts.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  );

drop policy if exists marketing_posts_update on public.marketing_posts;
create policy marketing_posts_update on public.marketing_posts
  for update to authenticated
  using (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_posts.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  )
  with check (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_posts.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  );

drop policy if exists marketing_posts_delete on public.marketing_posts;
create policy marketing_posts_delete on public.marketing_posts
  for delete to authenticated
  using (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_posts.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  );

-- marketing_post_runs
drop policy if exists marketing_post_runs_insert on public.marketing_post_runs;
create policy marketing_post_runs_insert on public.marketing_post_runs
  for insert to authenticated
  with check (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_post_runs.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  );

drop policy if exists marketing_post_runs_update on public.marketing_post_runs;
create policy marketing_post_runs_update on public.marketing_post_runs
  for update to authenticated
  using (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_post_runs.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  )
  with check (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_post_runs.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  );

-- marketing_post_targets
drop policy if exists marketing_post_targets_insert on public.marketing_post_targets;
create policy marketing_post_targets_insert on public.marketing_post_targets
  for insert to authenticated
  with check (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_post_targets.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  );

drop policy if exists marketing_post_targets_update on public.marketing_post_targets;
create policy marketing_post_targets_update on public.marketing_post_targets
  for update to authenticated
  using (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_post_targets.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  )
  with check (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_post_targets.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  );

-- marketing_publish_jobs
drop policy if exists marketing_publish_jobs_insert on public.marketing_publish_jobs;
create policy marketing_publish_jobs_insert on public.marketing_publish_jobs
  for insert to authenticated
  with check (
    exists (
      select 1 from public.workspace_members m
      where m.workspace_id = marketing_publish_jobs.workspace_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'seller')
    )
  );

-- meta_oauth_states
drop policy if exists meta_oauth_states_select on public.meta_oauth_states;
create policy meta_oauth_states_select on public.meta_oauth_states
  for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists meta_oauth_states_insert on public.meta_oauth_states;
create policy meta_oauth_states_insert on public.meta_oauth_states
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and private.is_workspace_member(workspace_id)
  );

drop policy if exists meta_oauth_states_delete on public.meta_oauth_states;
create policy meta_oauth_states_delete on public.meta_oauth_states
  for delete to authenticated
  using (user_id = (select auth.uid()));
