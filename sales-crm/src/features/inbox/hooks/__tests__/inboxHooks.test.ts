import { renderHook, waitFor } from '@testing-library/react'
import { beforeEach, describe, expect, it, vi } from 'vitest'

import { useMessageActions } from '@/features/inbox/hooks/useMessageActions'
import { useUnreadCount } from '@/features/inbox/hooks/useUnreadCount'
import {
  convertToLead,
  getMessageCounts,
  setMessageStatus,
} from '@/features/inbox/services/inboxService'

vi.mock('@/features/inbox/services/inboxService', () => ({
  convertToLead: vi.fn(),
  getMessageCounts: vi.fn(),
  setMessageStatus: vi.fn(),
}))

const counts = vi.mocked(getMessageCounts)
const answer = (n: number) => ({ data: { new: n } as never, error: null })

beforeEach(() => counts.mockReset())

describe('useUnreadCount', () => {
  it('does not load before sign-in', () => {
    const { result } = renderHook(() => useUnreadCount(false, 'dashboard'))
    expect(result.current).toBe(0)
    expect(counts).not.toHaveBeenCalled()
  })

  it('shows the number of new messages, and reloads when the page changes', async () => {
    counts.mockResolvedValueOnce(answer(5)).mockResolvedValueOnce(answer(4))
    const { result, rerender } = renderHook(({ page }) => useUnreadCount(true, page), {
      initialProps: { page: 'dashboard' },
    })
    await waitFor(() => expect(result.current).toBe(5))

    rerender({ page: 'inbox' })
    await waitFor(() => expect(result.current).toBe(4))
    expect(counts).toHaveBeenCalledTimes(2)
  })
})

describe('useMessageActions', () => {
  it('exposes convert-to-lead and status change', () => {
    const { result } = renderHook(() => useMessageActions())
    expect(result.current.convertToLead).toBe(convertToLead)
    expect(result.current.setStatus).toBe(setMessageStatus)
  })
})
