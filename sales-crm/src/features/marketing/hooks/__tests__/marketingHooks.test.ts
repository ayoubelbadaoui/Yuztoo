import { renderHook, waitFor } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'

import type { PostRun } from '@/features/marketing/domain/post'
import { useChannelConnect } from '@/features/marketing/hooks/useChannelConnect'
import { usePostActions } from '@/features/marketing/hooks/usePostActions'
import {
  cancelPost,
  getPostRuns,
  publishNow,
  retryFailedTargets,
} from '@/features/marketing/services/marketingService'
import {
  disconnectChannel,
  startMetaConnect,
} from '@/features/marketing/services/metaConnectService'

vi.mock('@/features/marketing/services/marketingService', () => ({
  cancelPost: vi.fn(),
  getPostRuns: vi.fn(),
  publishNow: vi.fn(),
  retryFailedTargets: vi.fn(),
}))
vi.mock('@/features/marketing/services/metaConnectService', () => ({
  disconnectChannel: vi.fn(),
  startMetaConnect: vi.fn(),
}))

describe('usePostActions', () => {
  it('loads the runs of this post and exposes its actions', async () => {
    const runs = [{ id: 'run-1' }] as PostRun[]
    vi.mocked(getPostRuns).mockResolvedValue({ data: runs, error: null })
    const { result } = renderHook(() => usePostActions('post-9'))

    await waitFor(() => expect(result.current.runs).toEqual(runs))
    expect(getPostRuns).toHaveBeenCalledWith('post-9')
    expect(result.current.publishNow).toBe(publishNow)
    expect(result.current.retryFailedTargets).toBe(retryFailedTargets)
    expect(result.current.cancelPost).toBe(cancelPost)
  })

  it('reloads the runs when another post opens', async () => {
    vi.mocked(getPostRuns).mockResolvedValue({ data: [], error: null })
    const { rerender } = renderHook(({ id }) => usePostActions(id), {
      initialProps: { id: 'a' },
    })
    rerender({ id: 'b' })
    await waitFor(() => expect(getPostRuns).toHaveBeenLastCalledWith('b'))
  })
})

describe('useChannelConnect', () => {
  it('exposes connect and disconnect', () => {
    const { result } = renderHook(() => useChannelConnect())
    expect(result.current.startMetaConnect).toBe(startMetaConnect)
    expect(result.current.disconnectChannel).toBe(disconnectChannel)
  })
})
