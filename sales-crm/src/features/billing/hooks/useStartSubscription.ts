import { useEffect, useState } from 'react'

import type { Quote } from '@/features/quotes/domain/quote'
import {
  getStartableQuotes,
  startSubscriptionFromQuote,
} from '@/features/billing/services/billingService'

/** Accepted quotes that can start a subscription, and the action to start one. */
export function useStartSubscription() {
  const [quotes, setQuotes] = useState<Quote[]>([])

  useEffect(() => {
    let cancelled = false
    void getStartableQuotes().then(({ data }) => {
      if (!cancelled) setQuotes(data ?? [])
    })
    return () => {
      cancelled = true
    }
  }, [])

  return { quotes, startFromQuote: startSubscriptionFromQuote }
}
