import { describe, expect, it } from 'vitest'

import type { PricingInput } from '@/features/quotes/domain/pricing'
import { computeTotals, quoteAmount } from '@/features/quotes/domain/pricing'

const base: PricingInput = {
  planId: 'essentielle',
  moduleIds: [],
  nfcQuantity: 0,
  engagementMonths: 1,
  freeMonths: 0,
  discountPercent: 0,
}

describe('quoteAmount', () => {
  it('equals the grand total of the price grid', () => {
    const quotes: PricingInput[] = [
      base,
      { ...base, planId: 'premium', moduleIds: ['boutique'], engagementMonths: 12 },
      { ...base, nfcQuantity: 2, freeMonths: 1, discountPercent: 15, engagementMonths: 24 },
    ]
    for (const quote of quotes) {
      expect(quoteAmount(quote)).toBe(computeTotals(quote).grandTotal)
    }
  })

  it('is a positive amount for a paid plan', () => {
    expect(quoteAmount(base)).toBeGreaterThan(0)
  })
})
