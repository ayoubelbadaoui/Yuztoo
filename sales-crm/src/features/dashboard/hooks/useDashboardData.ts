import { useEffect, useState } from 'react'

import { useAuth } from '@/features/auth/hooks/useAuth'
import type { Lead } from '@/features/leads/domain/lead'
import type { PipelineSummary } from '@/features/leads/services/leadService'
import {
  getPipelineSummary,
  getRecentLeads,
} from '@/features/leads/services/leadService'

type DashboardData = {
  leads: Lead[]
  summary: PipelineSummary[]
}

export function useDashboardData() {
  const { session } = useAuth()
  const workspaceId = session?.activeWorkspaceId ?? null

  const [data, setData] = useState<DashboardData | null>(null)
  const [error, setError] = useState<Error | null>(null)
  const [isLoading, setIsLoading] = useState(true)

  useEffect(() => {
    let cancelled = false

    const load = async () => {
      if (!workspaceId) {
        setData({ leads: [], summary: [] })
        setError(null)
        setIsLoading(false)
        return
      }

      setIsLoading(true)
      const [leadsResult, summaryResult] = await Promise.all([
        getRecentLeads(workspaceId),
        getPipelineSummary(workspaceId),
      ])
      if (cancelled) return

      const failure = leadsResult.error ?? summaryResult.error
      if (failure || !leadsResult.data || !summaryResult.data) {
        setError(failure ?? new Error('Données indisponibles'))
      } else {
        setError(null)
        setData({ leads: leadsResult.data, summary: summaryResult.data })
      }
      setIsLoading(false)
    }

    void load()
    return () => {
      cancelled = true
    }
  }, [workspaceId])

  return { data, error, isLoading }
}
