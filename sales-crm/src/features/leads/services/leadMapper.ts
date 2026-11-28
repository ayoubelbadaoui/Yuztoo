import type {
  Lead,
  LeadSource,
  LeadStage,
  LeadType,
  StorefrontStatus,
} from '@/features/leads/domain/lead'
import { UNASSIGNED_OWNER } from '@/features/leads/domain/lead'

export type LeadRow = {
  id: string
  workspace_id: string
  name: string
  company: string
  city: string
  type: LeadType
  stage: LeadStage
  amount: number | string
  owner: string
  instagram?: string | null
  email?: string | null
  phone?: string | null
  trade?: string | null
  priority?: number | null
  source?: LeadSource | string | null
  yuztoo_storefront?: boolean | null
  storefront_status?: StorefrontStatus | null
  updated_at: string
}

export const LEAD_SELECT =
  'id, workspace_id, name, company, city, type, stage, amount, owner, instagram, email, phone, trade, priority, source, yuztoo_storefront, storefront_status, updated_at'

/** Kanban cards — skip contact/storefront columns unused on the board. */
export const PIPELINE_LEAD_SELECT =
  'id, workspace_id, name, company, city, type, stage, amount, owner, trade, instagram, priority, source, updated_at'

const SOURCES: ReadonlySet<string> = new Set([
  'manual',
  'website',
  'inbound',
  'prospection',
  'referral',
  'salon',
  'social',
  'other',
])

function toSource(value: string | null | undefined): LeadSource {
  return value && SOURCES.has(value) ? (value as LeadSource) : 'manual'
}

export function toLead(row: LeadRow): Lead {
  const priority =
    row.priority === 1 ||
    row.priority === 2 ||
    row.priority === 3 ||
    row.priority === 4
      ? row.priority
      : null

  return {
    id: row.id,
    name: row.name,
    company: row.company || '—',
    city: row.city || '—',
    type: row.type,
    stage: row.stage,
    amount: Number(row.amount) || 0,
    owner: row.owner || UNASSIGNED_OWNER,
    updatedAt: row.updated_at,
    instagram: row.instagram ?? null,
    email: row.email ?? null,
    phone: row.phone ?? null,
    trade: row.trade ?? null,
    priority,
    source: toSource(row.source),
    yuztooStorefront: row.yuztoo_storefront ?? null,
    storefrontStatus: row.storefront_status ?? null,
  }
}

/** Empty optional text → null for DB. */
export function emptyToNull(value: string | null | undefined): string | null {
  const trimmed = value?.trim() ?? ''
  return trimmed === '' ? null : trimmed
}

export function normalizeInstagram(
  value: string | null | undefined,
): string | null {
  const raw = emptyToNull(value)
  if (!raw) return null
  return raw.replace(/^@+/, '')
}
