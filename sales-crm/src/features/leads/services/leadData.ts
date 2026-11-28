import type { Lead } from '@/features/leads/domain/lead'
import prospection from '@/features/leads/services/prospectionLeads.json'

/**
 * Local seed catalogue for modules still on mockStore (quotes, contracts,
 * billing, calendar). Live lead lists/CRUD go through `leadService` → Supabase.
 */
export const mockLeads: Lead[] = (prospection as Lead[]).map((lead) => ({
  ...lead,
  source: lead.source ?? 'prospection',
}))
