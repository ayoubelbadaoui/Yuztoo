import type { LeadType } from '@/features/leads/domain/lead'
import { createLead } from '@/features/leads/services/leadService'
import type {
  ConversationLead,
  SocialConversation,
  SocialMessage,
  SocialMessageStatus,
  SocialPlatform,
} from '@/features/social/domain/conversation'
import {
  isUsablePeerName,
  resolveDisplayName,
} from '@/features/social/domain/conversation'
import { supabase } from '@/lib/supabaseClient'

type Result<T> = { data: T | null; error: Error | null }

type LeadEmbed = {
  id: string
  name: string
  company: string
  type: LeadType
  stage: ConversationLead['stage']
  instagram: string | null
}

type ConversationRow = {
  id: string
  channel_id: string
  platform: string
  peer_name: string | null
  peer_scoped_id: string
  lead_id: string | null
  unread: number
  last_message_at: string
  last_inbound_at: string | null
  marketing_channels: { name: string } | null
  leads: LeadEmbed | LeadEmbed[] | null
}

type MessageRow = {
  id: string
  direction: 'in' | 'out'
  body: string | null
  status: SocialMessageStatus
  sent_at: string
}

function leadFromEmbed(
  raw: ConversationRow['leads'],
): ConversationLead | null {
  const row = Array.isArray(raw) ? raw[0] : raw
  if (!row) return null
  return {
    id: row.id,
    name: row.name,
    company: row.company || '—',
    type: row.type,
    stage: row.stage,
    instagram: row.instagram,
  }
}

function toConversation(
  row: ConversationRow,
  preview: string | null = null,
): SocialConversation {
  const lead = leadFromEmbed(row.leads)
  const peerName = row.peer_name
  return {
    id: row.id,
    channelId: row.channel_id,
    channelName: row.marketing_channels?.name ?? 'Compte inconnu',
    platform: row.platform === 'instagram' ? 'instagram' : 'messenger',
    peerName,
    peerScopedId: row.peer_scoped_id,
    displayName: resolveDisplayName(peerName, lead, row.peer_scoped_id),
    lead,
    unread: row.unread,
    lastMessageAt: row.last_message_at,
    lastInboundAt: row.last_inbound_at,
    lastPreview: preview,
  }
}

const CONVERSATION_SELECT = `
  id, channel_id, platform, peer_name, peer_scoped_id, lead_id,
  unread, last_message_at, last_inbound_at,
  marketing_channels ( name ),
  leads ( id, name, company, type, stage, instagram )
`

function normalizePerson(value: string): string {
  return value
    .normalize('NFD')
    .replace(/\p{M}/gu, '')
    .toLowerCase()
    .replace(/\s+/g, ' ')
    .trim()
}

/** Soft-link unmatched threads to leads with the same person name (workspace-scoped). */
async function autoLinkByName(
  workspaceId: string,
  rows: ConversationRow[],
): Promise<ConversationRow[]> {
  const unlinked = rows.filter(
    (row) => !row.lead_id && isUsablePeerName(row.peer_name),
  )
  if (unlinked.length === 0) return rows

  const { data: leads, error } = await supabase
    .from('leads')
    .select('id, name, company, type, stage, instagram')
    .eq('workspace_id', workspaceId)
    .limit(2000)
  if (error || !leads?.length) return rows

  const byName = new Map<string, LeadEmbed>()
  for (const lead of leads as LeadEmbed[]) {
    const key = normalizePerson(lead.name)
    if (key && !byName.has(key)) byName.set(key, lead)
  }

  const updates: { id: string; lead: LeadEmbed }[] = []
  for (const row of unlinked) {
    const key = normalizePerson(row.peer_name ?? '')
    const lead = byName.get(key)
    if (lead) updates.push({ id: row.id, lead })
  }
  if (updates.length === 0) return rows

  await Promise.all(
    updates.map(({ id, lead }) =>
      supabase
        .from('social_conversations')
        .update({ lead_id: lead.id })
        .eq('id', id)
        .eq('workspace_id', workspaceId),
    ),
  )

  const leadByConversation = new Map(updates.map((item) => [item.id, item.lead]))
  return rows.map((row) => {
    const lead = leadByConversation.get(row.id)
    if (!lead) return row
    return { ...row, lead_id: lead.id, leads: lead }
  })
}

async function loadPreviews(
  conversationIds: string[],
): Promise<Map<string, string>> {
  const map = new Map<string, string>()
  if (conversationIds.length === 0) return map

  const { data, error } = await supabase
    .from('social_messages')
    .select('conversation_id, body, sent_at')
    .in('conversation_id', conversationIds)
    .order('sent_at', { ascending: false })
    .limit(Math.min(600, conversationIds.length * 3))
  if (error || !data) return map

  for (const row of data) {
    const id = row.conversation_id as string
    if (map.has(id)) continue
    const body = (row.body as string | null)?.trim() ?? ''
    if (body) map.set(id, body.slice(0, 120))
  }
  return map
}

export async function getConversations(
  workspaceId: string,
): Promise<Result<SocialConversation[]>> {
  const { data, error } = await supabase
    .from('social_conversations')
    .select(CONVERSATION_SELECT)
    .eq('workspace_id', workspaceId)
    .order('last_message_at', { ascending: false })
    .limit(300)

  if (error) return { data: null, error: new Error(error.message) }

  let rows = (data ?? []) as unknown as ConversationRow[]
  rows = await autoLinkByName(workspaceId, rows)
  const previews = await loadPreviews(rows.map((row) => row.id))

  return {
    data: rows.map((row) => toConversation(row, previews.get(row.id) ?? null)),
    error: null,
  }
}

export async function getMessages(
  conversationId: string,
): Promise<Result<SocialMessage[]>> {
  const { data, error } = await supabase
    .from('social_messages')
    .select('id, direction, body, status, sent_at')
    .eq('conversation_id', conversationId)
    .order('sent_at', { ascending: true })
    .limit(200)

  if (error) return { data: null, error: new Error(error.message) }
  return {
    data: (data as MessageRow[]).map((row) => ({
      id: row.id,
      direction: row.direction,
      body: row.body ?? '',
      status: row.status,
      sentAt: row.sent_at,
    })),
    error: null,
  }
}

export async function linkConversationLead(
  workspaceId: string,
  conversationId: string,
  leadId: string,
): Promise<Result<true>> {
  const { error } = await supabase
    .from('social_conversations')
    .update({ lead_id: leadId })
    .eq('id', conversationId)
    .eq('workspace_id', workspaceId)
  if (error) return { data: null, error: new Error(error.message) }
  return { data: true, error: null }
}

/** Create a CRM lead from the Meta thread and attach it. */
export async function createLeadFromConversation(
  workspaceId: string,
  conversation: SocialConversation,
  type: LeadType = 'client',
): Promise<Result<ConversationLead>> {
  try {
    const name = resolveDisplayName(
      conversation.peerName,
      conversation.lead,
      conversation.peerScopedId,
    )
    const { data: lead, error } = await createLead({
      workspaceId,
      name: isUsablePeerName(name) ? name : 'Contact Meta',
      type,
      source: 'social',
      stage: 'contacted',
    })
    if (error || !lead) throw error ?? new Error('Création du lead impossible')

    const linked = await linkConversationLead(
      workspaceId,
      conversation.id,
      lead.id,
    )
    if (linked.error) throw linked.error

    return {
      data: {
        id: lead.id,
        name: lead.name,
        company: lead.company,
        type: lead.type,
        stage: lead.stage,
        instagram: lead.instagram,
      },
      error: null,
    }
  } catch (error) {
    return { data: null, error: error as Error }
  }
}

/**
 * `functions.invoke` masque le corps des réponses d'erreur : on lit la réponse
 * brute pour remonter le message métier (fenêtre fermée, compte déconnecté).
 */
export async function sendMessage(
  conversationId: string,
  text: string,
): Promise<Result<true>> {
  const { data, error } = await supabase.functions.invoke('meta-send-message', {
    body: { conversationId, text },
  })

  if (!error) return { data: true, error: null }

  const response = (error as { context?: Response }).context
  if (response && typeof response.json === 'function') {
    try {
      const payload = await response.json()
      if (payload?.error) return { data: null, error: new Error(payload.error) }
    } catch {
      // On retombe sur le message générique ci-dessous.
    }
  }
  return { data: null, error: new Error(data?.error ?? "L'envoi a échoué.") }
}

export async function markRead(conversationId: string): Promise<void> {
  await supabase
    .from('social_conversations')
    .update({ unread: 0 })
    .eq('id', conversationId)
}

/** L'abonnement temps réel vit ici pour garder les hooks sans Supabase. */
export function subscribeToWorkspaceMessages(
  workspaceId: string,
  onChange: () => void,
): () => void {
  const channel = supabase
    .channel(`social-${workspaceId}`)
    .on(
      'postgres_changes',
      {
        event: '*',
        schema: 'public',
        table: 'social_messages',
        filter: `workspace_id=eq.${workspaceId}`,
      },
      onChange,
    )
    .subscribe()

  return () => {
    void supabase.removeChannel(channel)
  }
}

export type { SocialPlatform }
