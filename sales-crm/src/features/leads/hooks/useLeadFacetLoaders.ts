import { useCallback } from 'react'

import type { MultiSearchOption } from '@/components/ui/MultiSearchSelect'
import type { LeadFacetField } from '@/features/leads/domain/leadFilters'
import { searchLeadFacetValues } from '@/features/leads/services/leadService'

/** Search-as-you-type loaders for the trade, city and owner filters. */
export function useLeadFacetLoaders(workspaceId: string | null) {
  const loadFacet = useCallback(
    (field: LeadFacetField) => async (query: string) => {
      if (!workspaceId) return [] as MultiSearchOption[]
      const { data } = await searchLeadFacetValues(workspaceId, field, query)
      return (data ?? []).map((value) => ({ id: value, label: value }))
    },
    [workspaceId],
  )

  const loadTrades = useCallback(
    (query: string) => loadFacet('trade')(query),
    [loadFacet],
  )
  const loadCities = useCallback(
    (query: string) => loadFacet('city')(query),
    [loadFacet],
  )
  const loadOwners = useCallback(
    (query: string) => loadFacet('owner')(query),
    [loadFacet],
  )

  return { loadTrades, loadCities, loadOwners }
}
