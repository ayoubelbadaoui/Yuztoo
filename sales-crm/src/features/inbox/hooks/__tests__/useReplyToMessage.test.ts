import { act, renderHook } from '@testing-library/react'
import { beforeEach, describe, expect, it, vi } from 'vitest'

import { useReplyToMessage } from '@/features/inbox/hooks/useReplyToMessage'
import { replyToMessage } from '@/features/inbox/services/inboxService'

vi.mock('@/features/inbox/services/inboxService', () => ({
  replyToMessage: vi.fn(),
}))

const reply = vi.mocked(replyToMessage)

describe('useReplyToMessage', () => {
  beforeEach(() => reply.mockReset())

  it('sends the body for this message and resolves true', async () => {
    reply.mockResolvedValue({ data: null, error: null } as never)
    const { result } = renderHook(() => useReplyToMessage('msg-7'))

    let ok = false
    await act(async () => {
      ok = await result.current.send('Bonjour')
    })

    expect(reply).toHaveBeenCalledWith('msg-7', 'Bonjour')
    expect(ok).toBe(true)
    expect(result.current.error).toBeNull()
    expect(result.current.isBusy).toBe(false)
  })

  it('resolves false and exposes the error, which can be cleared', async () => {
    reply.mockResolvedValue({ data: null, error: new Error('Réseau') } as never)
    const { result } = renderHook(() => useReplyToMessage('msg-7'))

    let ok = true
    await act(async () => {
      ok = await result.current.send('Bonjour')
    })
    expect(ok).toBe(false)
    expect(result.current.error).toBe('Réseau')

    act(() => result.current.clearError())
    expect(result.current.error).toBeNull()
  })
})
