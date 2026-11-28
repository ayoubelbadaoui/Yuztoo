import { useCallback, useState } from 'react'

import type { Lead } from '@/features/leads/domain/lead'
import { getLeadById } from '@/features/leads/services/leadService'

/** Loads one full lead (e.g. to open its edit panel from another screen). */
export function useOpenLead(workspaceId: string | null) {
  const [isOpening, setIsOpening] = useState(false)

  const openLead = useCallback(
    async (leadId: string): Promise<Lead | null> => {
      if (!workspaceId) return null
      setIsOpening(true)
      const { data } = await getLeadById(workspaceId, leadId)
      setIsOpening(false)
      return data
    },
    [workspaceId],
  )

  return { openLead, isOpening }
}
