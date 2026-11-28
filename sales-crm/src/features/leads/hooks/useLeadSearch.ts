import { useEffect, useState } from 'react'

import type { Lead } from '@/features/leads/domain/lead'
import { searchLeads } from '@/features/leads/services/leadService'

/** Debounced lead search for pickers; a late answer for an old query is dropped. */
export function useLeadSearch(
  workspaceId: string,
  query: string,
  limit = 8,
  delayMs = 280,
) {
  const [results, setResults] = useState<Lead[]>([])
  const [isSearching, setIsSearching] = useState(false)

  useEffect(() => {
    let cancelled = false
    const timer = window.setTimeout(() => {
      setIsSearching(true)
      void searchLeads(workspaceId, query, limit).then(({ data }) => {
        if (cancelled) return
        setResults(data ?? [])
        setIsSearching(false)
      })
    }, delayMs)
    return () => {
      cancelled = true
      window.clearTimeout(timer)
    }
  }, [query, workspaceId, limit, delayMs])

  return { results, isSearching }
}
