import type { LeadSource, LeadStage } from '@/features/leads/domain/lead'
import {
  leadSourceLabels,
  leadStageLabels,
  priorityLabels,
} from '@/features/leads/domain/lead'

/** Active filters for the leads table — all optional, AND-combined. */
export type LeadListFilters = {
  sources: LeadSource[]
  stages: LeadStage[]
  priorities: Array<1 | 2 | 3 | 4>
  owners: string[]
  trades: string[]
  cities: string[]
  /** null = any; true = has storefront; false = no storefront */
  storefront: boolean | null
}

export const emptyLeadFilters: LeadListFilters = {
  sources: [],
  stages: [],
  priorities: [],
  owners: [],
  trades: [],
  cities: [],
  storefront: null,
}

/** Low-cardinality enums present in the workspace (never métiers/villes). */
export type LeadEnumFacets = {
  sources: LeadSource[]
  stages: LeadStage[]
  priorities: Array<1 | 2 | 3 | 4>
}

export type LeadFacetField = 'trade' | 'city' | 'owner'

export type LeadFilterChip = {
  id: string
  label: string
  remove: (filters: LeadListFilters) => LeadListFilters
}

export function countActiveFilters(filters: LeadListFilters): number {
  return (
    filters.sources.length +
    filters.stages.length +
    filters.priorities.length +
    filters.owners.length +
    filters.trades.length +
    filters.cities.length +
    (filters.storefront === null ? 0 : 1)
  )
}

/** Removable tokens for the active-filter bar — selected values only. */
export function leadFilterChips(filters: LeadListFilters): LeadFilterChip[] {
  const chips: LeadFilterChip[] = []

  for (const source of filters.sources) {
    chips.push({
      id: `source:${source}`,
      label: leadSourceLabels[source],
      remove: (current) => ({
        ...current,
        sources: current.sources.filter((item) => item !== source),
      }),
    })
  }
  for (const stage of filters.stages) {
    chips.push({
      id: `stage:${stage}`,
      label: leadStageLabels[stage],
      remove: (current) => ({
        ...current,
        stages: current.stages.filter((item) => item !== stage),
      }),
    })
  }
  for (const priority of filters.priorities) {
    chips.push({
      id: `priority:${priority}`,
      label: priorityLabels[priority],
      remove: (current) => ({
        ...current,
        priorities: current.priorities.filter((item) => item !== priority),
      }),
    })
  }
  for (const owner of filters.owners) {
    chips.push({
      id: `owner:${owner}`,
      label: owner,
      remove: (current) => ({
        ...current,
        owners: current.owners.filter((item) => item !== owner),
      }),
    })
  }
  for (const trade of filters.trades) {
    chips.push({
      id: `trade:${trade}`,
      label: trade,
      remove: (current) => ({
        ...current,
        trades: current.trades.filter((item) => item !== trade),
      }),
    })
  }
  for (const city of filters.cities) {
    chips.push({
      id: `city:${city}`,
      label: city,
      remove: (current) => ({
        ...current,
        cities: current.cities.filter((item) => item !== city),
      }),
    })
  }
  if (filters.storefront === true) {
    chips.push({
      id: 'storefront:yes',
      label: 'Avec vitrine',
      remove: (current) => ({ ...current, storefront: null }),
    })
  }
  if (filters.storefront === false) {
    chips.push({
      id: 'storefront:no',
      label: 'Sans vitrine',
      remove: (current) => ({ ...current, storefront: null }),
    })
  }

  return chips
}
