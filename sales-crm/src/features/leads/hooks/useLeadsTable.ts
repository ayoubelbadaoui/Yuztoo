import { useEffect, useState } from 'react'

import { useAuth } from '@/features/auth/hooks/useAuth'
import type { Lead, LeadType } from '@/features/leads/domain/lead'
import { LEAD_PAGE_SIZE } from '@/features/leads/domain/lead'
import type {
  LeadEnumFacets,
  LeadListFilters,
} from '@/features/leads/domain/leadFilters'
import {
  countActiveFilters,
  emptyLeadFilters,
} from '@/features/leads/domain/leadFilters'
import type { LeadSortKey } from '@/features/leads/services/leadService'
import {
  getLeadCounts,
  getLeadEnumFacets,
  getLeads,
} from '@/features/leads/services/leadService'

export type LeadSegment = LeadType | 'all'

type Counts = { all: number; merchant: number; client: number }

const SEARCH_DEBOUNCE_MS = 350

export function useLeadsTable(initialSegment: LeadSegment) {
  const { session } = useAuth()
  const workspaceId = session?.activeWorkspaceId ?? null

  const [segment, setSegmentState] = useState<LeadSegment>(initialSegment)
  const [search, setSearchState] = useState('')
  const [debouncedSearch, setDebouncedSearch] = useState('')
  const [filters, setFiltersState] = useState<LeadListFilters>(emptyLeadFilters)
  const [enums] = useState<LeadEnumFacets>(() => getLeadEnumFacets())
  const [sortKey, setSortKey] = useState<LeadSortKey>('updatedAt')
  const [sortAsc, setSortAsc] = useState(false)
  const [page, setPage] = useState(1)
  const [pageSize, setPageSizeState] = useState(LEAD_PAGE_SIZE)

  const [leads, setLeads] = useState<Lead[]>([])
  const [total, setTotal] = useState(0)
  const [totalPages, setTotalPages] = useState(1)
  const [counts, setCounts] = useState<Counts | null>(null)
  const [error, setError] = useState<Error | null>(null)
  const [isLoading, setIsLoading] = useState(true)
  const [revision, setRevision] = useState(0)

  useEffect(() => {
    setSegmentState(initialSegment)
    setPage(1)
  }, [initialSegment])

  useEffect(() => {
    const timer = window.setTimeout(() => {
      setDebouncedSearch(search.trim())
    }, SEARCH_DEBOUNCE_MS)
    return () => window.clearTimeout(timer)
  }, [search])

  useEffect(() => {
    setPage(1)
  }, [debouncedSearch])

  /** Segment totals — only when workspace changes or after mutations. */
  useEffect(() => {
    let cancelled = false
    if (!workspaceId) {
      setCounts({ all: 0, merchant: 0, client: 0 })
      return
    }
    void getLeadCounts(workspaceId).then(({ data, error: countsError }) => {
      if (cancelled) return
      if (countsError) {
        setError(countsError)
        return
      }
      if (data) setCounts(data)
    })
    return () => {
      cancelled = true
    }
  }, [workspaceId, revision])

  useEffect(() => {
    let cancelled = false

    const load = async () => {
      if (!workspaceId) {
        setLeads([])
        setTotal(0)
        setTotalPages(1)
        setError(null)
        setIsLoading(false)
        return
      }

      setIsLoading(true)
      const leadsResult = await getLeads({
        workspaceId,
        type: segment,
        search: debouncedSearch,
        filters,
        sortKey,
        sortAsc,
        page,
        pageSize,
      })
      if (cancelled) return

      if (leadsResult.error || !leadsResult.data) {
        setError(leadsResult.error ?? new Error('Données indisponibles'))
      } else {
        setError(null)
        setLeads(leadsResult.data.items)
        setTotal(leadsResult.data.total)
        setTotalPages(leadsResult.data.totalPages)
        if (leadsResult.data.page !== page) setPage(leadsResult.data.page)
      }
      setIsLoading(false)
    }

    void load()
    return () => {
      cancelled = true
    }
  }, [
    workspaceId,
    segment,
    debouncedSearch,
    filters,
    sortKey,
    sortAsc,
    page,
    pageSize,
    revision,
  ])

  const setSegment = (next: LeadSegment) => {
    setSegmentState(next)
    setPage(1)
  }

  const setSearch = (next: string) => {
    setSearchState(next)
  }

  const setFilters = (next: LeadListFilters) => {
    setFiltersState(next)
    setPage(1)
  }

  const setPageSize = (next: number) => {
    setPageSizeState(next)
    setPage(1)
  }

  const toggleSort = (key: LeadSortKey) => {
    setPage(1)
    if (key === sortKey) {
      setSortAsc((current) => !current)
      return
    }
    setSortKey(key)
    setSortAsc(false)
  }

  return {
    segment,
    setSegment,
    search,
    setSearch,
    filters,
    setFilters,
    filterCount: countActiveFilters(filters),
    enums,
    sortKey,
    sortAsc,
    toggleSort,
    page,
    setPage,
    pageSize,
    setPageSize,
    total,
    totalPages,
    leads,
    counts,
    error,
    isLoading,
    reload: () => setRevision((current) => current + 1),
  }
}
