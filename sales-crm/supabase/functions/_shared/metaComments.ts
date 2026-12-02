/**
 * Facebook and Instagram expose comments differently (Meta docs, IG Comment):
 *   FB  message / created_time / from{name}  · reply: POST /{id}/comments · likes ✓
 *   IG  text / timestamp / from{username}    · reply: POST /{id}/replies  · likes ✗
 * Asking IG for FB fields makes Graph refuse the whole call, so each platform
 * gets its own fields and mapping. Pure module: tested from the CRM suite.
 */

export type ChannelKind = 'facebook-page' | 'instagram'

export type CrmComment = {
  id: string
  message: string
  createdAt: string
  fromName: string
  fromId: string | null
  likeCount: number
  replyCount: number
  canReply: boolean
  canDelete: boolean
  canLike: boolean
  likedByPage: boolean
  isHidden: boolean
  parentId: string | null
  replies: CrmComment[]
}

type FacebookComment = {
  id?: string
  message?: string
  created_time?: string
  like_count?: number
  comment_count?: number
  can_comment?: boolean
  can_remove?: boolean
  is_hidden?: boolean
  user_likes?: boolean
  from?: { id?: string; name?: string }
  parent?: { id?: string }
  comments?: { data?: FacebookComment[] }
}

type InstagramComment = {
  id?: string
  text?: string
  timestamp?: string
  username?: string
  like_count?: number
  hidden?: boolean
  from?: { id?: string; username?: string }
  replies?: { data?: InstagramComment[] }
}

export type GraphComment = FacebookComment & InstagramComment

const FB_FIELDS =
  'id,from{id,name},message,created_time,like_count,comment_count,can_comment,can_remove,is_hidden,user_likes,parent{id}'

const IG_FIELDS = 'id,text,timestamp,username,from{id,username},like_count,hidden'

/** Page size of the list — actions only accept comments the list shows. */
export const COMMENTS_LIMIT = 50

/**
 * FB `filter=toplevel` + nested replies: `stream` returned every reply twice
 * (once flat, once under its parent).
 */
export function commentsListPath(kind: ChannelKind, objectId: string): string {
  if (kind === 'instagram') {
    const fields = `${IG_FIELDS},replies{${IG_FIELDS}}`
    return `/${objectId}/comments?limit=${COMMENTS_LIMIT}&fields=${encodeURIComponent(fields)}`
  }
  const fields = `${FB_FIELDS},comments.limit(25){${FB_FIELDS}}`
  return `/${objectId}/comments?filter=toplevel&limit=${COMMENTS_LIMIT}&fields=${encodeURIComponent(fields)}`
}

/** Where a reply goes: the post itself, or under one comment. */
export function replyPath(
  kind: ChannelKind,
  objectId: string,
  commentId: string | null,
): string {
  if (!commentId) return `/${objectId}/comments`
  return kind === 'instagram' ? `/${commentId}/replies` : `/${commentId}/comments`
}

function mapFacebook(row: FacebookComment, isReply: boolean): CrmComment {
  const replies = isReply
    ? []
    : (row.comments?.data ?? []).map((reply) => mapFacebook(reply, true))
  return {
    id: row.id ?? '',
    message: row.message ?? '',
    createdAt: row.created_time ?? new Date().toISOString(),
    fromName: row.from?.name ?? 'Utilisateur',
    fromId: row.from?.id ?? null,
    likeCount: row.like_count ?? 0,
    replyCount: row.comment_count ?? replies.length,
    canReply: row.can_comment !== false,
    canDelete: row.can_remove !== false,
    canLike: true,
    likedByPage: Boolean(row.user_likes),
    isHidden: Boolean(row.is_hidden),
    parentId: row.parent?.id ?? null,
    replies,
  }
}

function mapInstagram(row: InstagramComment, parentId: string | null): CrmComment {
  const id = row.id ?? ''
  const replies = parentId
    ? []
    : (row.replies?.data ?? []).map((reply) => mapInstagram(reply, id))
  const username = row.from?.username ?? row.username
  return {
    id,
    message: row.text ?? '',
    createdAt: row.timestamp ?? new Date().toISOString(),
    fromName: username ? `@${username}` : 'Utilisateur',
    fromId: row.from?.id ?? null,
    likeCount: row.like_count ?? 0,
    replyCount: replies.length,
    // IG: replies only to top-level, visible comments.
    canReply: !parentId && !row.hidden,
    canDelete: true,
    canLike: false,
    likedByPage: false,
    isHidden: Boolean(row.hidden),
    parentId,
    replies,
  }
}

export function mapComments(kind: ChannelKind, rows: GraphComment[]): CrmComment[] {
  return kind === 'instagram'
    ? rows.map((row) => mapInstagram(row, null))
    : rows.map((row) => mapFacebook(row, false))
}

/** Every id the list shows, replies included. */
export function commentIds(comments: CrmComment[]): Set<string> {
  const ids = new Set<string>()
  for (const comment of comments) {
    if (comment.id) ids.add(comment.id)
    for (const reply of comment.replies) if (reply.id) ids.add(reply.id)
  }
  return ids
}

export function commentsUnsupportedMessage(graphMessage: string): string | null {
  const lower = graphMessage.toLowerCase()
  if (
    lower.includes('nonexisting field (comments)') ||
    lower.includes('nonexisting field(comments)') ||
    lower.includes('unsupported get request')
  ) {
    return 'Les commentaires ne sont pas disponibles sur ce type de publication Meta (ex. Story).'
  }
  return null
}
