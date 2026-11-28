import { renderHook, waitFor } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'

import type { Quote } from '@/features/quotes/domain/quote'
import { usePublicQuote } from '@/features/quotes/hooks/usePublicQuote'
import { getQuoteByShareToken } from '@/features/quotes/services/quoteService'

vi.mock('@/features/quotes/services/quoteService', () => ({
  getQuoteByShareToken: vi.fn(),
}))

const byToken = vi.mocked(getQuoteByShareToken)

describe('usePublicQuote', () => {
  it('loads the quote of the share link', async () => {
    byToken.mockResolvedValue({ data: { id: 'DV-3' } as Quote, error: null })
    const { result } = renderHook(() => usePublicQuote('share-1'))

    expect(result.current.isLoading).toBe(true)
    await waitFor(() => expect(result.current.isLoading).toBe(false))
    expect(byToken).toHaveBeenCalledWith('share-1')
    expect(result.current.quote?.id).toBe('DV-3')
  })

  it('ends loading with no quote for an unknown link', async () => {
    byToken.mockResolvedValue({ data: null, error: new Error('Devis introuvable') })
    const { result } = renderHook(() => usePublicQuote('bad'))
    await waitFor(() => expect(result.current.isLoading).toBe(false))
    expect(result.current.quote).toBeNull()
  })
})
