import { jsonResponse, withCors } from '../_shared/cors.ts'
import { isMetaId, isUuid } from '../_shared/guards.ts'
import {
  type ChannelKind,
  type CrmComment,
  commentIds,
  commentsListPath,
  commentsUnsupportedMessage,
  type GraphComment,
  mapComments,
  replyPath,
} from '../_shared/metaComments.ts'
import { createAdminClient, createUserClient } from '../_shared/supabase.ts'

const GRAPH_VERSION = 'v22.0'

const ACTIONS = new Set(['list', 'reply', 'delete', 'like', 'unlike'] as const)

type Action = 'list' | 'reply' | 'delete' | 'like' | 'unlike'

async function graphGet<T>(
  path: string,
  token: string,
): Promise<{ ok: true; data: T } | { ok: false; message: string }> {
  const res = await fetch(`https://graph.facebook.com/${GRAPH_VERSION}${path}`, {
    headers: { Authorization: `Bearer ${token}` },
  })
  const json = await res.json().catch(() => ({}))
  if (!res.ok) {
    return { ok: false, message: json?.error?.message ?? 'Graph GET failed' }
  }
  return { ok: true, data: json as T }
}

async function graphSend<T>(
  method: 'POST' | 'DELETE',
  path: string,
  token: string,
  body?: Record<string, unknown>,
): Promise<{ ok: true; data: T } | { ok: false; message: string }> {
  const res = await fetch(`https://graph.facebook.com/${GRAPH_VERSION}${path}`, {
    method,
    headers: {
      Authorization: `Bearer ${token}`,
      ...(body ? { 'Content-Type': 'application/json' } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  })
  const json = await res.json().catch(() => ({}))
  if (!res.ok) {
    return {
      ok: false,
      message: json?.error?.message ?? `Graph ${method} failed`,
    }
  }
  return { ok: true, data: json as T }
}

async function assertMember(
  authHeader: string,
  workspaceId: string,
): Promise<{ ok: true; userId: string } | { ok: false; status: number; error: string }> {
  const userClient = createUserClient(authHeader)
  const {
    data: { user },
    error,
  } = await userClient.auth.getUser()
  if (error || !user) return { ok: false, status: 401, error: 'Unauthorized' }

  const { data: membership } = await userClient
    .from('workspace_members')
    .select('role')
    .eq('workspace_id', workspaceId)
    .eq('user_id', user.id)
    .maybeSingle()
  if (!membership || !['owner', 'admin', 'seller'].includes(membership.role)) {
    return { ok: false, status: 403, error: 'Forbidden' }
  }
  return { ok: true, userId: user.id }
}

/** HTTP 200 + ok:false so supabase-js surfaces the real message instead of "non-2xx". */
function bizError(error: string) {
  return jsonResponse({ ok: false, error }, 200)
}

/** Loads the comments of one published post as the CRM shows them. */
async function listComments(
  kind: ChannelKind,
  objectId: string,
  token: string,
): Promise<
  | { ok: true; comments: CrmComment[] }
  | { ok: false; message: string; unsupported: string | null }
> {
  const listed = await graphGet<{ data?: GraphComment[] }>(
    commentsListPath(kind, objectId),
    token,
  )
  if (!listed.ok) {
    return {
      ok: false,
      message: listed.message,
      unsupported: commentsUnsupportedMessage(listed.message),
    }
  }
  return { ok: true, comments: mapComments(kind, listed.data.data ?? []) }
}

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
      action?: Action
      workspaceId?: string
      postId?: string
      channelId?: string
      commentId?: string | null
      message?: string
    }

    if (!body.action || !body.workspaceId || !body.postId || !body.channelId) {
      return bizError('action, workspaceId, postId, channelId required')
    }
    if (!ACTIONS.has(body.action)) {
      return bizError('Unknown action')
    }
    if (!isUuid(body.workspaceId) || !isUuid(body.postId) || !isUuid(body.channelId)) {
      return bizError('Identifiants invalides')
    }
    // Pasted into a Graph path with the page token: digits only, so it can
    // never point at another object (a page post, `me/accounts`, …).
    const commentId = body.commentId?.trim() || null
    if (commentId && !isMetaId(commentId)) {
      return bizError('Commentaire invalide')
    }

    const member = await assertMember(authHeader, body.workspaceId)
    if (!member.ok) {
      return jsonResponse({ ok: false, error: member.error }, member.status)
    }

    const admin = createAdminClient()
    const { data: post } = await admin
      .from('marketing_posts')
      .select('id, format')
      .eq('id', body.postId)
      .eq('workspace_id', body.workspaceId)
      .maybeSingle()

    if (!post) {
      return bizError('Publication introuvable')
    }

    if (post.format === 'story') {
      return jsonResponse({
        ok: true,
        comments: [],
        unsupported: true,
        error:
          'Les Stories Facebook / Instagram n’exposent pas de fil de commentaires via l’API Meta.',
      })
    }

    const { data: target } = await admin
      .from('marketing_post_targets')
      .select('meta_post_id, status, channel_id')
      .eq('post_id', body.postId)
      .eq('channel_id', body.channelId)
      .eq('workspace_id', body.workspaceId)
      .maybeSingle()

    if (!target?.meta_post_id || target.status !== 'published') {
      return bizError('Publication Meta introuvable pour ce compte')
    }

    const { data: channel } = await admin
      .from('marketing_channels')
      .select('id, kind, workspace_id, status')
      .eq('id', body.channelId)
      .eq('workspace_id', body.workspaceId)
      .maybeSingle()
    if (!channel) {
      return bizError('Compte introuvable')
    }
    if (channel.status === 'disconnected') {
      return bizError('Ce compte est déconnecté : reconnectez-le pour gérer les commentaires.')
    }

    const { data: cred } = await admin
      .from('meta_channel_credentials')
      .select('access_token')
      .eq('channel_id', body.channelId)
      .maybeSingle()
    if (!cred?.access_token) {
      return bizError('Jeton Meta manquant')
    }

    const token = cred.access_token as string
    const objectId = target.meta_post_id as string
    const kind = channel.kind as ChannelKind

    if (body.action === 'list') {
      const listed = await listComments(kind, objectId, token)
      if (!listed.ok) {
        if (listed.unsupported) {
          return jsonResponse({
            ok: true,
            comments: [],
            unsupported: true,
            error: listed.unsupported,
          })
        }
        return bizError(listed.message)
      }
      return jsonResponse({ ok: true, comments: listed.comments })
    }

    if ((body.action === 'like' || body.action === 'unlike') && kind === 'instagram') {
      return bizError('Instagram ne permet pas d’aimer un commentaire via l’API Meta.')
    }
    if (body.action !== 'reply' && !commentId) {
      return bizError('commentId required')
    }

    // Acting on a comment: it must be one this post shows, not any object
    // the page token can reach.
    if (commentId) {
      const listed = await listComments(kind, objectId, token)
      if (!listed.ok) {
        return bizError(listed.unsupported ?? listed.message)
      }
      if (!commentIds(listed.comments).has(commentId)) {
        return bizError('Commentaire introuvable sur cette publication')
      }
    }

    if (body.action === 'reply') {
      const message = body.message?.trim() ?? ''
      if (!message) {
        return bizError('Message vide')
      }
      const created = await graphSend<{ id?: string }>(
        'POST',
        replyPath(kind, objectId, commentId),
        token,
        { message },
      )
      if (!created.ok) {
        return bizError(
          commentsUnsupportedMessage(created.message) ?? created.message,
        )
      }
      return jsonResponse({ ok: true, id: created.data.id ?? null })
    }

    if (body.action === 'delete') {
      const deleted = await graphSend<{ success?: boolean }>(
        'DELETE',
        `/${commentId}`,
        token,
      )
      if (!deleted.ok) {
        return bizError(deleted.message)
      }
      return jsonResponse({ ok: true })
    }

    const liked = await graphSend<{ success?: boolean }>(
      body.action === 'like' ? 'POST' : 'DELETE',
      `/${commentId}/likes`,
      token,
    )
    if (!liked.ok) {
      return bizError(liked.message)
    }
    return jsonResponse({ ok: true })
  } catch (error) {
    console.error('meta-post-comments', String(error))
    return jsonResponse({ ok: false, error: 'Comment action failed' }, 500)
  }
}

Deno.serve(withCors(handle))
