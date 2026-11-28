import type { LeadStage, LeadType } from '@/features/leads/domain/lead'

export type SocialPlatform = 'messenger' | 'instagram'

export type SocialMessageDirection = 'in' | 'out'

export type SocialMessageStatus =
  | 'queued'
  | 'sent'
  | 'delivered'
  | 'read'
  | 'failed'

/** CRM lead linked to a Meta thread (when matched or created). */
export type ConversationLead = {
  id: string
  name: string
  company: string
  type: LeadType
  stage: LeadStage
  instagram: string | null
}

export type SocialConversation = {
  id: string
  channelId: string
  channelName: string
  platform: SocialPlatform
  /** Raw Meta peer label (may be null / “Facebook user”). */
  peerName: string | null
  peerScopedId: string
  /** Best label for UI — lead name > real peer name > fallback. */
  displayName: string
  lead: ConversationLead | null
  unread: number
  lastMessageAt: string
  lastInboundAt: string | null
  lastPreview: string | null
}

export type SocialMessage = {
  id: string
  direction: SocialMessageDirection
  body: string
  status: SocialMessageStatus
  sentAt: string
}

const WINDOW_MS = 24 * 60 * 60 * 1000

const GENERIC_PEER =
  /^(facebook user|instagram user|instagram user)$/i

/** True when Meta gave a usable person name (not a placeholder). */
export function isUsablePeerName(name: string | null | undefined): boolean {
  const trimmed = name?.trim() ?? ''
  if (trimmed.length < 2) return false
  if (GENERIC_PEER.test(trimmed)) return false
  if (/^Contact\s/i.test(trimmed)) return false
  return true
}

export function resolveDisplayName(
  peerName: string | null,
  lead: ConversationLead | null,
  peerScopedId: string,
): string {
  if (lead?.name.trim()) return lead.name.trim()
  if (isUsablePeerName(peerName)) return peerName!.trim()
  const tail = peerScopedId.slice(-4)
  return tail ? `Contact ·${tail}` : 'Contact Meta'
}

export function initialsFromName(name: string): string {
  const parts = name
    .replace(/^Contact\s*·?/i, '')
    .trim()
    .split(/\s+/)
    .filter(Boolean)
  if (parts.length === 0) return '?'
  if (parts.length === 1) return parts[0]!.slice(0, 2).toUpperCase()
  return `${parts[0]![0] ?? ''}${parts[parts.length - 1]![0] ?? ''}`.toUpperCase()
}

/**
 * Meta n'accepte une réponse que dans les 24 h suivant le dernier message du
 * contact ; on l'affiche pour éviter un envoi qui échouerait côté serveur.
 */
export function replyWindow(lastInboundAt: string | null): {
  isOpen: boolean
  hoursLeft: number
} {
  if (!lastInboundAt) return { isOpen: false, hoursLeft: 0 }
  const left = WINDOW_MS - (Date.now() - new Date(lastInboundAt).getTime())
  return {
    isOpen: left > 0,
    hoursLeft: Math.max(0, Math.floor(left / 3_600_000)),
  }
}

export function platformLabel(platform: SocialPlatform): string {
  return platform === 'instagram' ? 'Instagram' : 'Facebook'
}

export type PlatformFilter = 'all' | SocialPlatform

export const platformFilters: PlatformFilter[] = [
  'all',
  'instagram',
  'messenger',
]

export const platformFilterLabels: Record<PlatformFilter, string> = {
  all: 'Tous',
  instagram: 'Instagram',
  messenger: 'Facebook',
}

/** Conversation count + unread per tab, for the IG / FB split. */
export function countByPlatform(
  conversations: SocialConversation[],
): Record<PlatformFilter, { total: number; unread: number }> {
  const empty = () => ({ total: 0, unread: 0 })
  const counts = { all: empty(), instagram: empty(), messenger: empty() }
  for (const conversation of conversations) {
    for (const key of ['all', conversation.platform] as const) {
      counts[key].total += 1
      if (conversation.unread > 0) counts[key].unread += 1
    }
  }
  return counts
}
