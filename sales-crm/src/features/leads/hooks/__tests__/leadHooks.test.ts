import { act, renderHook } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

import type { Lead } from '@/features/leads/domain/lead'
import { useLeadFacetLoaders } from '@/features/leads/hooks/useLeadFacetLoaders'
import { useLeadSearch } from '@/features/leads/hooks/useLeadSearch'
import { useOpenLead } from '@/features/leads/hooks/useOpenLead'
import {
  getLeadById,
  searchLeadFacetValues,
  searchLeads,
} from '@/features/leads/services/leadService'

vi.mock('@/features/leads/services/leadService', () => ({
  getLeadById: vi.fn(),
  searchLeadFacetValues: vi.fn(),
  searchLeads: vi.fn(),
}))

const lead = (id: string) => ({ id, name: `Lead ${id}` }) as Lead
const getById = vi.mocked(getLeadById)
const facets = vi.mocked(searchLeadFacetValues)
const search = vi.mocked(searchLeads)

beforeEach(() => {
  getById.mockReset()
  facets.mockReset()
  search.mockReset()
})

describe('useOpenLead', () => {
  it('loads the lead of the workspace', async () => {
    getById.mockResolvedValue({ data: lead('L1'), error: null })
    const { result } = renderHook(() => useOpenLead('ws-1'))

    let out: Lead | null = null
    await act(async () => {
      out = await result.current.openLead('L1')
    })
    expect(getById).toHaveBeenCalledWith('ws-1', 'L1')
    expect(out).toEqual(lead('L1'))
    expect(result.current.isOpening).toBe(false)
  })

  it('does nothing without a workspace', async () => {
    const { result } = renderHook(() => useOpenLead(null))
    let out: Lead | null = lead('x')
    await act(async () => {
      out = await result.current.openLead('L1')
    })
    expect(out).toBeNull()
    expect(getById).not.toHaveBeenCalled()
  })

  it('returns null when the lead is not found', async () => {
    getById.mockResolvedValue({ data: null, error: new Error('introuvable') })
    const { result } = renderHook(() => useOpenLead('ws-1'))
    let out: Lead | null = lead('x')
    await act(async () => {
      out = await result.current.openLead('L9')
    })
    expect(out).toBeNull()
  })
})

describe('useLeadFacetLoaders', () => {
  it('asks the right facet and maps values to options', async () => {
    facets.mockResolvedValue({ data: ['Bijouterie', 'Boulangerie'], error: null })
    const { result } = renderHook(() => useLeadFacetLoaders('ws-1'))

    await expect(result.current.loadTrades('b')).resolves.toEqual([
      { id: 'Bijouterie', label: 'Bijouterie' },
      { id: 'Boulangerie', label: 'Boulangerie' },
    ])
    expect(facets).toHaveBeenLastCalledWith('ws-1', 'trade', 'b')

    await result.current.loadCities('bel')
    expect(facets).toHaveBeenLastCalledWith('ws-1', 'city', 'bel')
    await result.current.loadOwners('sa')
    expect(facets).toHaveBeenLastCalledWith('ws-1', 'owner', 'sa')
  })

  it('returns no options on error or without a workspace', async () => {
    facets.mockResolvedValue({ data: null, error: new Error('x') })
    const { result } = renderHook(() => useLeadFacetLoaders('ws-1'))
    await expect(result.current.loadTrades('b')).resolves.toEqual([])

    facets.mockClear()
    const { result: noWs } = renderHook(() => useLeadFacetLoaders(null))
    await expect(noWs.current.loadCities('b')).resolves.toEqual([])
    expect(facets).not.toHaveBeenCalled()
  })
})

describe('useLeadSearch', () => {
  beforeEach(() => vi.useFakeTimers())
  afterEach(() => vi.useRealTimers())

  it('waits for the debounce, then shows the results', async () => {
    search.mockResolvedValue({ data: [lead('L1')], error: null })
    const { result } = renderHook(() => useLeadSearch('ws-1', 'Ana'))

    expect(search).not.toHaveBeenCalled()
    await act(async () => {
      await vi.advanceTimersByTimeAsync(280)
    })
    expect(search).toHaveBeenCalledWith('ws-1', 'Ana', 8)
    expect(result.current.results).toEqual([lead('L1')])
    expect(result.current.isSearching).toBe(false)
  })

  it('only searches the last query typed', async () => {
    search.mockResolvedValue({ data: [], error: null })
    const { rerender } = renderHook(({ q }) => useLeadSearch('ws-1', q), {
      initialProps: { q: 'A' },
    })
    rerender({ q: 'An' })
    rerender({ q: 'Ana' })
    await act(async () => {
      await vi.advanceTimersByTimeAsync(300)
    })
    expect(search).toHaveBeenCalledTimes(1)
    expect(search).toHaveBeenCalledWith('ws-1', 'Ana', 8)
  })

  it('drops a late answer for an old query', async () => {
    let resolveOld!: (v: { data: Lead[]; error: null }) => void
    search
      .mockReturnValueOnce(new Promise((r) => (resolveOld = r)))
      .mockResolvedValueOnce({ data: [lead('new')], error: null })

    const { result, rerender } = renderHook(({ q }) => useLeadSearch('ws-1', q), {
      initialProps: { q: 'old' },
    })
    await act(async () => {
      await vi.advanceTimersByTimeAsync(280)
    })
    rerender({ q: 'new' })
    await act(async () => {
      await vi.advanceTimersByTimeAsync(280)
    })
    await act(async () => {
      resolveOld({ data: [lead('old')], error: null })
    })
    expect(result.current.results).toEqual([lead('new')])
  })
})
