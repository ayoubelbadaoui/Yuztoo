import { jsonResponse, withCors } from '../_shared/cors.ts'
import { isUuid } from '../_shared/guards.ts'
import {
  claimRunJobs,
  finalizePostStatus,
  publishToChannel,
  settleRun,
} from '../_shared/metaPublish.ts'
import { createAdminClient, createUserClient } from '../_shared/supabase.ts'

async function handle(req: Request): Promise<Response> {
  try {
    if (req.method !== 'POST') {
      return jsonResponse({ ok: false, error: 'Method not allowed' }, 405)
    }

    const authHeader = req.headers.get('Authorization')
    if (!authHeader?.startsWith('Bearer ')) {
      return jsonResponse({ ok: false, error: 'Unauthorized' }, 401)
    }

    const body = (await req.json().catch(() => ({}))) as {
      workspaceId?: string
      postId?: string
      runId?: string
    }
    if (!isUuid(body.workspaceId) || !isUuid(body.postId)) {
      return jsonResponse(
        { ok: false, error: 'workspaceId and postId required' },
        400,
      )
    }

    const userClient = createUserClient(authHeader)
    const {
      data: { user },
      error: userError,
    } = await userClient.auth.getUser()
    if (userError || !user) {
      return jsonResponse({ ok: false, error: 'Unauthorized' }, 401)
    }

    const { data: membership } = await userClient
      .from('workspace_members')
      .select('role')
      .eq('workspace_id', body.workspaceId)
      .eq('user_id', user.id)
      .maybeSingle()
    if (!membership || !['owner', 'admin', 'seller'].includes(membership.role)) {
      return jsonResponse({ ok: false, error: 'Forbidden' }, 403)
    }

    const admin = createAdminClient()
    const { data: post } = await admin
      .from('marketing_posts')
      .select(
        'id, workspace_id, format, caption, link_url, media_id, status, marketing_media ( public_url, mime_type )',
      )
      .eq('id', body.postId)
      .eq('workspace_id', body.workspaceId)
      .maybeSingle()

    if (!post) {
      return jsonResponse({ ok: false, error: 'Post not found' }, 404)
    }

    const mediaRaw = post.marketing_media as
      | { public_url: string; mime_type: string }
      | Array<{ public_url: string; mime_type: string }>
      | null
    const media = Array.isArray(mediaRaw) ? (mediaRaw[0] ?? null) : mediaRaw

    let runId: string | null = null
    if (body.runId) {
      // Must be a run of THIS post: claiming jobs of another post would
      // publish (or block) the wrong thing.
      const { data: ownRun } = isUuid(body.runId)
        ? await admin
            .from('marketing_post_runs')
            .select('id')
            .eq('id', body.runId)
            .eq('post_id', post.id)
            .maybeSingle()
        : { data: null }
      if (!ownRun) {
        return jsonResponse({ ok: false, error: 'Run not found' }, 404)
      }
      runId = ownRun.id
    } else {
      const { data: dueRun } = await admin
        .from('marketing_post_runs')
        .select('id')
        .eq('post_id', post.id)
        .in('status', ['pending', 'failed'])
        .order('occurrence_index', { ascending: true })
        .limit(1)
        .maybeSingle()
      runId = dueRun?.id ?? null
    }

    const { data: targets } = await admin
      .from('marketing_post_targets')
      .select('id, channel_id, status')
      .eq('post_id', post.id)

    // Queue-era posts: publish only the channels whose job we claimed, so the
    // cron worker can never publish the same occurrence a second time.
    const queue = runId ? await claimRunJobs(admin, runId) : null
    const usesQueue = Boolean(queue && queue.total > 0)
    if (usesQueue && queue!.claimed.size === 0) {
      return jsonResponse({
        ok: false,
        error: 'Cette publication est déjà en cours d’envoi.',
      })
    }

    if (runId) {
      await admin
        .from('marketing_post_runs')
        .update({
          status: 'publishing',
          updated_at: new Date().toISOString(),
        })
        .eq('id', runId)
    }

    await admin
      .from('marketing_posts')
      .update({ status: 'publishing', updated_at: new Date().toISOString() })
      .eq('id', post.id)

    let published = 0
    let failed = 0

    for (const target of targets ?? []) {
      const jobId = usesQueue ? queue!.claimed.get(target.channel_id) : undefined
      if (usesQueue && !jobId) continue
      // Recurring runs re-publish even if a previous occurrence succeeded.
      if (target.status === 'published' && !runId) {
        published += 1
        continue
      }

      await admin
        .from('marketing_post_targets')
        .update({
          status: 'pending',
          error: null,
          updated_at: new Date().toISOString(),
        })
        .eq('id', target.id)

      const result = await publishToChannel(admin, {
        workspaceId: post.workspace_id,
        channelId: target.channel_id,
        caption: post.caption,
        linkUrl: post.link_url,
        mediaUrl: media?.public_url ?? null,
        mimeType: media?.mime_type ?? null,
        format: post.format,
      })

      if (!result.ok) {
        failed += 1
        await admin
          .from('marketing_post_targets')
          .update({
            status: 'failed',
            error: result.error,
            updated_at: new Date().toISOString(),
          })
          .eq('id', target.id)

        if (jobId) {
          await admin
            .from('marketing_publish_jobs')
            .update({
              status: 'failed',
              last_error: result.error,
              updated_at: new Date().toISOString(),
            })
            .eq('id', jobId)
        }
        continue
      }

      published += 1
      await admin
        .from('marketing_post_targets')
        .update({
          status: 'published',
          error: null,
          permalink: result.permalink,
          meta_post_id: result.metaPostId,
          meta_container_id: result.metaContainerId,
          updated_at: new Date().toISOString(),
        })
        .eq('id', target.id)

      if (jobId) {
        await admin
          .from('marketing_publish_jobs')
          .update({
            status: 'done',
            last_error: null,
            updated_at: new Date().toISOString(),
          })
          .eq('id', jobId)
      }
    }

    // Claimed jobs with no target row (deleted channel) must not stay running.
    if (usesQueue) {
      const targetChannels = new Set((targets ?? []).map((t) => t.channel_id))
      const orphanJobs = [...queue!.claimed.entries()]
        .filter(([channelId]) => !targetChannels.has(channelId))
        .map(([, id]) => id)
      if (orphanJobs.length > 0) {
        await admin
          .from('marketing_publish_jobs')
          .update({
            status: 'failed',
            last_error: 'Compte retiré de la publication',
            updated_at: new Date().toISOString(),
          })
          .in('id', orphanJobs)
      }
    }

    if (runId) {
      const settled = usesQueue ? await settleRun(admin, runId) : null
      if (!settled) {
        await admin
          .from('marketing_post_runs')
          .update({
            status:
              published > 0 && failed > 0
                ? 'partial'
                : published > 0
                  ? 'published'
                  : 'failed',
            updated_at: new Date().toISOString(),
          })
          .eq('id', runId)
      }
    }

    const status = await finalizePostStatus(admin, post.id, published, failed)

    return jsonResponse({ ok: true, status, published, failed })
  } catch (error) {
    console.error('meta-publish-post', String(error))
    return jsonResponse({ ok: false, error: 'Publish failed' }, 500)
  }
}

Deno.serve(withCors(handle))
