import { useCallback, useState } from 'react'

import { replyToMessage } from '@/features/inbox/services/inboxService'

/** Sends a reply to an inbox message; resolves `true` once it is sent. */
export function useReplyToMessage(messageId: string) {
  const [isBusy, setIsBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const send = useCallback(
    async (body: string): Promise<boolean> => {
      setIsBusy(true)
      const { error: failure } = await replyToMessage(messageId, body)
      setIsBusy(false)
      if (failure) {
        setError(failure.message)
        return false
      }
      return true
    },
    [messageId],
  )

  const clearError = useCallback(() => setError(null), [])

  return { send, isBusy, error, clearError }
}
