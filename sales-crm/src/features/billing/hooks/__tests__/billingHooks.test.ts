import { renderHook, waitFor } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'

import { useDunningActions } from '@/features/billing/hooks/useDunningActions'
import { useStartSubscription } from '@/features/billing/hooks/useStartSubscription'
import {
  getStartableQuotes,
  markInvoicePaid,
  retryPayment,
  startSubscriptionFromQuote,
} from '@/features/billing/services/billingService'
import type { Quote } from '@/features/quotes/domain/quote'

vi.mock('@/features/billing/services/billingService', () => ({
  getStartableQuotes: vi.fn(),
  markInvoicePaid: vi.fn(),
  retryPayment: vi.fn(),
  startSubscriptionFromQuote: vi.fn(),
}))

describe('useStartSubscription', () => {
  it('loads the startable quotes and exposes the start action', async () => {
    const quotes = [{ id: 'DV-2' }] as Quote[]
    vi.mocked(getStartableQuotes).mockResolvedValue({ data: quotes, error: null })
    const { result } = renderHook(() => useStartSubscription())

    await waitFor(() => expect(result.current.quotes).toEqual(quotes))
    expect(result.current.startFromQuote).toBe(startSubscriptionFromQuote)
  })
})

describe('useDunningActions', () => {
  it('exposes mark-paid and retry', () => {
    const { result } = renderHook(() => useDunningActions())
    expect(result.current.markPaid).toBe(markInvoicePaid)
    expect(result.current.retry).toBe(retryPayment)
  })
})
