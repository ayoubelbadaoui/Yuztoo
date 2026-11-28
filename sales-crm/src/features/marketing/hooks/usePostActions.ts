import { useEffect, useState } from 'react'

import type { PostRun } from '@/features/marketing/domain/post'
import {
  cancelPost,
  getPostRuns,
  publishNow,
  retryFailedTargets,
} from '@/features/marketing/services/marketingService'

/** Publication history of one post, and its publish / retry / cancel actions. */
export function usePostActions(postId: string) {
  const [runs, setRuns] = useState<PostRun[]>([])

  useEffect(() => {
    let cancelled = false
    void getPostRuns(postId).then(({ data }) => {
      if (!cancelled) setRuns(data ?? [])
    })
    return () => {
      cancelled = true
    }
  }, [postId])

  return { runs, publishNow, retryFailedTargets, cancelPost }
}
