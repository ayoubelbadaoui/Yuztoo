import { act, renderHook } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

import {
  useActuMerchantSearch,
  useActuTestClientSearch,
} from '@/features/cms-app/hooks/useNewsLookups'
import { useSlotCrop } from '@/features/cms-app/hooks/useSlotCrop'
import { cropImageToSlot } from '@/features/cms-app/services/cmsMediaService'
import {
  findActuTestClient,
  searchActuMerchants,
} from '@/features/cms-app/services/yuztooNewsLookupService'

vi.mock('@/features/cms-app/services/yuztooNewsLookupService', () => ({
  findActuTestClient: vi.fn(),
  searchActuMerchants: vi.fn(),
}))
vi.mock('@/features/cms-app/services/cmsMediaService', () => ({
  cropImageToSlot: vi.fn(),
}))

const merchants = vi.mocked(searchActuMerchants)
const clients = vi.mocked(findActuTestClient)

describe('news lookups', () => {
  beforeEach(() => {
    vi.useFakeTimers()
    merchants.mockReset()
    clients.mockReset()
  })
  afterEach(() => vi.useRealTimers())

  it('searches shops by name after 300 ms', async () => {
    merchants.mockResolvedValue({ data: [{ id: 'm1' }] as never, error: null })
    const { result } = renderHook(() => useActuMerchantSearch())

    act(() => result.current.setQuery('fleur'))
    expect(result.current.isSearching).toBe(true)
    await act(async () => {
      await vi.advanceTimersByTimeAsync(299)
    })
    expect(merchants).not.toHaveBeenCalled()
    await act(async () => {
      await vi.advanceTimersByTimeAsync(1)
    })
    expect(merchants).toHaveBeenCalledWith({ search: 'fleur' })
    expect(result.current.results).toEqual([{ id: 'm1' }])
    expect(result.current.isSearching).toBe(false)
  })

  it('looks up the test client after 500 ms and reports errors', async () => {
    clients.mockResolvedValue({ data: null, error: new Error('Bridge KO') })
    const { result } = renderHook(() => useActuTestClientSearch())

    act(() => result.current.setQuery('ana@test.fr'))
    await act(async () => {
      await vi.advanceTimersByTimeAsync(300)
    })
    expect(clients).not.toHaveBeenCalled()
    await act(async () => {
      await vi.advanceTimersByTimeAsync(200)
    })
    expect(clients).toHaveBeenCalledWith('ana@test.fr')
    expect(result.current.error).toBe('Bridge KO')
    expect(result.current.results).toEqual([])
  })
})

describe('useSlotCrop', () => {
  it('hands over the media service crop', () => {
    const { result } = renderHook(() => useSlotCrop())
    expect(result.current.cropToSlot).toBe(cropImageToSlot)
  })
})
