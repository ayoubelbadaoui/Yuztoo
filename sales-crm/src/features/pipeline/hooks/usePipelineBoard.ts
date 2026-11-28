import { useCallback, useEffect, useState } from 'react'

import { useAuth } from '@/features/auth/hooks/useAuth'
import type { Lead, LeadStage } from '@/features/leads/domain/lead'
import type {
  PipelineBoardData,
  PipelineStageStat,
} from '@/features/leads/services/leadService'
import {
  getLeadsByStage,
  updateLeadStage,
} from '@/features/leads/services/leadService'

export function usePipelineBoard() {
  const { session } = useAuth()
  const workspaceId = session?.activeWorkspaceId ?? null

  const [board, setBoard] = useState<PipelineBoardData | null>(null)
  const [error, setError] = useState<Error | null>(null)
  const [isLoading, setIsLoading] = useState(true)

  const load = useCallback(async () => {
    if (!workspaceId) {
      setBoard(null)
      setError(null)
      setIsLoading(false)
      return
    }

    setIsLoading(true)
    const { data, error: failure } = await getLeadsByStage(workspaceId)
    if (failure || !data) {
      setError(failure ?? new Error('Pipeline indisponible'))
    } else {
      setError(null)
      setBoard(data)
    }
    setIsLoading(false)
  }, [workspaceId])

  useEffect(() => {
    void load()
  }, [load])

  /**
   * Optimistic move: the card lands where it was dropped immediately, and we
   * only reload if the service rejects the change.
   */
  const moveLead = useCallback(
    async (lead: Lead, stage: LeadStage, index: number) => {
      setBoard((current) => {
        if (!current) return current
        const columns = { ...current.columns }
        for (const key of Object.keys(columns) as LeadStage[]) {
          columns[key] = columns[key].filter((item) => item.id !== lead.id)
        }
        const column = [...columns[stage]]
        column.splice(index, 0, { ...lead, stage })
        columns[stage] = column

        const stats = { ...current.stats } as Record<LeadStage, PipelineStageStat>
        const from = lead.stage
        if (from !== stage) {
          stats[from] = {
            count: Math.max(0, stats[from].count - 1),
            amount: Math.max(0, stats[from].amount - lead.amount),
          }
          stats[stage] = {
            count: stats[stage].count + 1,
            amount: stats[stage].amount + lead.amount,
          }
        }

        return { ...current, columns, stats }
      })

      const { error: failure } = await updateLeadStage(lead.id, stage)
      if (failure) {
        setError(failure)
        await load()
      }
    },
    [load],
  )

  return { board, error, isLoading, moveLead, reload: load }
}
