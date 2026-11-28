import { useEffect, useState } from 'react'

import { getMessageCounts } from '@/features/inbox/services/inboxService'

/**
 * Number of new inbox messages for the sidebar badge. Reloads whenever
 * `refreshKey` changes (the shell passes the active page).
 */
export function useUnreadCount(enabled: boolean, refreshKey: unknown) {
  const [unread, setUnread] = useState(0)

  useEffect(() => {
    if (!enabled) return
    void getMessageCounts().then(({ data }) => setUnread(data?.new ?? 0))
  }, [enabled, refreshKey])

  return unread
}
