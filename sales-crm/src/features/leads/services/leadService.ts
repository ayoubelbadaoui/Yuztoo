import type {
  Lead,
  LeadSource,
  LeadStage,
  LeadType,
} from '@/features/leads/domain/lead'
import {
  LEAD_PAGE_SIZE,
  leadSourceOrder,
  leadStageOrder,
  PIPELINE_STAGE_CAP,
  UNASSIGNED_OWNER,
} from '@/features/leads/domain/lead'
import type {
  LeadEnumFacets,
  LeadFacetField,
  LeadListFilters,
} from '@/features/leads/domain/leadFilters'
import { emptyLeadFilters } from '@/features/leads/domain/leadFilters'
import {
  emptyToNull,
  LEAD_SELECT,
  normalizeInstagram,
  toLead,
  type LeadRow,
} from '@/features/leads/services/leadMapper'
import { supabase } from '@/lib/supabaseClient'

type Result<T> = { data: T | null; error: Error | null }

export type LeadSortKey = 'updatedAt' | 'name' | 'amount' | 'stage'

export type LeadQuery = {
  workspaceId: string
  type?: LeadType | 'all'
  search?: string
  filters?: LeadListFilters
  sortKey?: LeadSortKey
  sortAsc?: boolean
  page?: number
  pageSize?: number
}

export type LeadPage = {
  items: Lead[]
  total: number
  page: number
  pageSize: number
  totalPages: number
}

const SORT_COLUMN: Record<LeadSortKey, string> = {
  updatedAt: 'updated_at',
  name: 'name',
  amount: 'amount',
  stage: 'stage',
}

function requireWorkspace(workspaceId: string | null | undefined): string {
  if (!workspaceId) throw new Error('Aucun espace de travail actif')
  return workspaceId
}

/**
 * Paginated lead list. Always prefer this for tables — never ship the full
 * catalogue to the browser when the CRM grows to thousands of rows.
 */
export async function getLeads(
  query: LeadQuery,
): Promise<Result<LeadPage>> {
  try {
    const workspaceId = requireWorkspace(query.workspaceId)
    const {
      type = 'all',
      search = '',
      filters = emptyLeadFilters,
      sortKey = 'updatedAt',
      sortAsc = false,
      page: rawPage = 1,
      pageSize: rawSize = LEAD_PAGE_SIZE,
    } = query
    const pageSize = Math.min(100, Math.max(1, rawSize))
    const page = Math.max(1, rawPage)
    const from = (page - 1) * pageSize
    const to = from + pageSize - 1
    const normalized = search.trim()

    let builder = supabase
      .from('leads')
      .select(LEAD_SELECT, { count: 'exact' })
      .eq('workspace_id', workspaceId)

    if (type !== 'all') builder = builder.eq('type', type)
    if (filters.sources.length) builder = builder.in('source', filters.sources)
    if (filters.stages.length) builder = builder.in('stage', filters.stages)
    if (filters.priorities.length) {
      builder = builder.in('priority', filters.priorities)
    }
    if (filters.owners.length) builder = builder.in('owner', filters.owners)
    if (filters.trades.length) builder = builder.in('trade', filters.trades)
    if (filters.cities.length) builder = builder.in('city', filters.cities)
    if (filters.storefront === true) {
      builder = builder.eq('yuztoo_storefront', true)
    } else if (filters.storefront === false) {
      builder = builder.or(
        'yuztoo_storefront.is.null,yuztoo_storefront.eq.false',
      )
    }
    if (normalized) {
      const pattern = `%${normalized}%`
      builder = builder.or(
        [
          `name.ilike.${pattern}`,
          `company.ilike.${pattern}`,
          `city.ilike.${pattern}`,
          `owner.ilike.${pattern}`,
          `instagram.ilike.${pattern}`,
          `email.ilike.${pattern}`,
          `phone.ilike.${pattern}`,
          `trade.ilike.${pattern}`,
        ].join(','),
      )
    }

    builder = builder.order(SORT_COLUMN[sortKey], { ascending: sortAsc })
    if (sortKey !== 'name') {
      builder = builder.order('name', { ascending: true })
    }

    const { data, error, count } = await builder.range(from, to)
    if (error) throw new Error(error.message)

    const total = count ?? 0
    const totalPages = Math.max(1, Math.ceil(total / pageSize))
    const safePage = Math.min(page, totalPages)

    return {
      data: {
        items: ((data ?? []) as LeadRow[]).map(toLead),
        total,
        page: safePage,
        pageSize,
        totalPages,
      },
      error: null,
    }
  } catch (error) {
    return { data: null, error: error as Error }
  }
}

/**
 * Enum filter options — domain constants only (no Supabase round-trip).
 * High-cardinality fields use `searchLeadFacetValues` RPC.
 */
export function getLeadEnumFacets(): LeadEnumFacets {
  return {
    sources: [...leadSourceOrder],
    stages: [...leadStageOrder, 'lost'],
    priorities: [1, 2, 3, 4],
  }
}

/** Typeahead via DISTINCT RPC — one small payload, not hundreds of duplicate rows. */
export async function searchLeadFacetValues(
  workspaceId: string,
  field: LeadFacetField,
  query: string,
  limit = 25,
): Promise<Result<string[]>> {
  try {
    const ws = requireWorkspace(workspaceId)
    const cap = Math.min(50, Math.max(5, limit))
    const { data, error } = await supabase.rpc('search_lead_facet_values', {
      p_workspace_id: ws,
      p_field: field,
      p_query: query.trim(),
      p_limit: cap,
    })
    if (error) throw new Error(error.message)
    const values = (data ?? [])
      .map((row: { value: string | null }) => row.value?.trim() ?? '')
      .filter(Boolean)
    return { data: values, error: null }
  } catch (error) {
    return { data: null, error: error as Error }
  }
}

/** Bounded search for pickers (devis, contrats…). */
export async function searchLeads(
  workspaceId: string,
  search = '',
  limit = 50,
): Promise<Result<Lead[]>> {
  try {
    const ws = requireWorkspace(workspaceId)
    const cap = Math.min(100, Math.max(1, limit))
    const normalized = search.trim()

    let builder = supabase
      .from('leads')
      .select(LEAD_SELECT)
      .eq('workspace_id', ws)
      .order('name', { ascending: true })
      .limit(cap)

    if (normalized) {
      const pattern = `%${normalized}%`
      builder = builder.or(
        `name.ilike.${pattern},company.ilike.${pattern},email.ilike.${pattern}`,
      )
    }

    const { data, error } = await builder
    if (error) throw new Error(error.message)
    return { data: ((data ?? []) as LeadRow[]).map(toLead), error: null }
  } catch (error) {
    return { data: null, error: error as Error }
  }
}

export async function getLeadById(
  workspaceId: string,
  id: string,
): Promise<Result<Lead>> {
  try {
    const ws = requireWorkspace(workspaceId)
    const { data, error } = await supabase
      .from('leads')
      .select(LEAD_SELECT)
      .eq('workspace_id', ws)
      .eq('id', id)
      .maybeSingle()
    if (error) throw new Error(error.message)
    if (!data) throw new Error(`Lead ${id} introuvable`)
    return { data: toLead(data as LeadRow), error: null }
  } catch (error) {
    return { data: null, error: error as Error }
  }
}

export async function getLeadCounts(
  workspaceId: string,
): Promise<Result<{ all: number; merchant: number; client: number }>> {
  try {
    const ws = requireWorkspace(workspaceId)
    const countOnly = (type?: LeadType) => {
      let builder = supabase
        .from('leads')
        .select('id', { count: 'exact', head: true })
        .eq('workspace_id', ws)
      if (type) builder = builder.eq('type', type)
      return builder
    }

    const [all, merchant, client] = await Promise.all([
      countOnly(),
      countOnly('merchant'),
      countOnly('client'),
    ])
    const failure = all.error ?? merchant.error ?? client.error
    if (failure) throw new Error(failure.message)

    return {
      data: {
        all: all.count ?? 0,
        merchant: merchant.count ?? 0,
        client: client.count ?? 0,
      },
      error: null,
    }
  } catch (error) {
    return { data: null, error: error as Error }
  }
}

export type PipelineStageStat = {
  count: number
  amount: number
}

export type PipelineBoardData = {
  columns: Record<LeadStage, Lead[]>
  stats: Record<LeadStage, PipelineStageStat>
  limitPerStage: number
}

function emptyPipelineColumns(): Record<LeadStage, Lead[]> {
  const columns = {} as Record<LeadStage, Lead[]>
  for (const stage of leadStageOrder) columns[stage] = []
  columns.lost = []
  return columns
}

function emptyPipelineStats(): Record<LeadStage, PipelineStageStat> {
  const stats = {} as Record<LeadStage, PipelineStageStat>
  for (const stage of leadStageOrder) stats[stage] = { count: 0, amount: 0 }
  stats.lost = { count: 0, amount: 0 }
  return stats
}

/** Capped kanban board + true stage totals (RPC — no full-table download). */
export async function getLeadsByStage(
  workspaceId: string,
  limitPerStage = PIPELINE_STAGE_CAP,
): Promise<Result<PipelineBoardData>> {
  try {
    const ws = requireWorkspace(workspaceId)
    const cap = Math.min(100, Math.max(1, limitPerStage))
    const [boardResult, statsResult] = await Promise.all([
      supabase.rpc('fetch_pipeline_board', {
        p_workspace_id: ws,
        p_limit_per_stage: cap,
      }),
      supabase.rpc('pipeline_stage_stats', { p_workspace_id: ws }),
    ])
    if (boardResult.error) throw new Error(boardResult.error.message)
    if (statsResult.error) throw new Error(statsResult.error.message)

    const columns = emptyPipelineColumns()
    for (const row of (boardResult.data ?? []) as LeadRow[]) {
      const lead = toLead(row)
      columns[lead.stage].push(lead)
    }

    const stats = emptyPipelineStats()
    for (const row of statsResult.data ?? []) {
      const stage = row.stage as LeadStage
      if (!(stage in stats)) continue
      stats[stage] = {
        count: Number(row.lead_count) || 0,
        amount: Number(row.amount_total) || 0,
      }
    }

    return {
      data: { columns, stats, limitPerStage: cap },
      error: null,
    }
  } catch (error) {
    return { data: null, error: error as Error }
  }
}

export type LeadPatch = Partial<
  Pick<
    Lead,
    | 'name'
    | 'company'
    | 'city'
    | 'type'
    | 'stage'
    | 'amount'
    | 'owner'
    | 'email'
    | 'phone'
    | 'instagram'
    | 'trade'
    | 'priority'
    | 'source'
  >
>

/** Last line of defence before the data layer; the form validates for UX only. */
export async function updateLead(
  id: string,
  patch: LeadPatch,
): Promise<Result<Lead>> {
  try {
    if (patch.name !== undefined && patch.name.trim() === '') {
      throw new Error('Le nom est obligatoire')
    }
    if (patch.amount !== undefined && patch.amount < 0) {
      throw new Error('Le montant ne peut pas être négatif')
    }

    const row: Record<string, unknown> = {}
    if (patch.name !== undefined) row.name = patch.name.trim()
    if (patch.company !== undefined) row.company = patch.company.trim()
    if (patch.city !== undefined) row.city = patch.city.trim()
    if (patch.type !== undefined) row.type = patch.type
    if (patch.stage !== undefined) row.stage = patch.stage
    if (patch.amount !== undefined) row.amount = patch.amount
    if (patch.owner !== undefined) row.owner = patch.owner
    if (patch.email !== undefined) row.email = emptyToNull(patch.email)
    if (patch.phone !== undefined) row.phone = emptyToNull(patch.phone)
    if (patch.instagram !== undefined) {
      row.instagram = normalizeInstagram(patch.instagram)
    }
    if (patch.trade !== undefined) row.trade = emptyToNull(patch.trade)
    if (patch.priority !== undefined) row.priority = patch.priority
    if (patch.source !== undefined) row.source = patch.source

    const { data, error } = await supabase
      .from('leads')
      .update(row)
      .eq('id', id)
      .select(LEAD_SELECT)
      .single()
    if (error) throw new Error(error.message)
    return { data: toLead(data as LeadRow), error: null }
  } catch (error) {
    return { data: null, error: error as Error }
  }
}

export async function updateLeadStage(
  id: string,
  stage: LeadStage,
): Promise<Result<Lead>> {
  return updateLead(id, { stage })
}

export type NewLead = {
  workspaceId: string
  name: string
  /** Required — how the lead entered the CRM. */
  source: LeadSource
  company?: string
  city?: string
  type?: LeadType
  stage?: LeadStage
  amount?: number
  owner?: string
  email?: string | null
  phone?: string | null
  instagram?: string | null
  trade?: string | null
  priority?: 1 | 2 | 3 | 4 | null
}

export async function createLead(input: NewLead): Promise<Result<Lead>> {
  try {
    const workspaceId = requireWorkspace(input.workspaceId)
    if (!input.name.trim()) throw new Error('Le nom est obligatoire')
    if (!input.source) throw new Error('La source du lead est obligatoire')
    if (input.amount !== undefined && input.amount < 0) {
      throw new Error('Le montant ne peut pas être négatif')
    }

    const { data, error } = await supabase
      .from('leads')
      .insert({
        workspace_id: workspaceId,
        name: input.name.trim(),
        company: input.company?.trim() || '',
        city: input.city?.trim() || '',
        type: input.type ?? 'merchant',
        stage: input.stage ?? 'new',
        amount: input.amount ?? 0,
        owner: input.owner?.trim() || UNASSIGNED_OWNER,
        email: emptyToNull(input.email),
        phone: emptyToNull(input.phone),
        instagram: normalizeInstagram(input.instagram),
        trade: emptyToNull(input.trade),
        priority: input.priority ?? null,
        source: input.source,
      })
      .select(LEAD_SELECT)
      .single()
    if (error) throw new Error(error.message)
    return { data: toLead(data as LeadRow), error: null }
  } catch (error) {
    return { data: null, error: error as Error }
  }
}

export async function getRecentLeads(
  workspaceId: string,
  limit = 5,
): Promise<Result<Lead[]>> {
  try {
    const ws = requireWorkspace(workspaceId)
    const { data, error } = await supabase
      .from('leads')
      .select(LEAD_SELECT)
      .eq('workspace_id', ws)
      .order('updated_at', { ascending: false })
      .limit(limit)
    if (error) throw new Error(error.message)
    return { data: ((data ?? []) as LeadRow[]).map(toLead), error: null }
  } catch (error) {
    return { data: null, error: error as Error }
  }
}

export type PipelineSummary = {
  stage: LeadStage
  count: number
  amount: number
}

export async function getPipelineSummary(
  workspaceId: string,
): Promise<Result<PipelineSummary[]>> {
  try {
    const ws = requireWorkspace(workspaceId)
    const { data, error } = await supabase.rpc('pipeline_stage_stats', {
      p_workspace_id: ws,
    })
    if (error) throw new Error(error.message)

    const byStage = new Map<LeadStage, PipelineSummary>()
    for (const row of data ?? []) {
      const stage = row.stage as LeadStage
      byStage.set(stage, {
        stage,
        count: Number(row.lead_count) || 0,
        amount: Number(row.amount_total) || 0,
      })
    }

    const summary = leadStageOrder.map(
      (stage) => byStage.get(stage) ?? { stage, count: 0, amount: 0 },
    )
    return { data: summary, error: null }
  } catch (error) {
    return { data: null, error: error as Error }
  }
}
