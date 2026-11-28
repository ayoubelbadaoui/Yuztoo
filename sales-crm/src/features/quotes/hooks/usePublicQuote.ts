import { useEffect, useState } from 'react'

import type { Quote } from '@/features/quotes/domain/quote'
import { getQuoteByShareToken } from '@/features/quotes/services/quoteService'

/** The quote behind a public share link. */
export function usePublicQuote(token: string) {
  const [quote, setQuote] = useState<Quote | null>(null)
  const [isLoading, setIsLoading] = useState(true)

  useEffect(() => {
    let cancelled = false
    void getQuoteByShareToken(token).then(({ data }) => {
      if (cancelled) return
      setQuote(data)
      setIsLoading(false)
    })
    return () => {
      cancelled = true
    }
  }, [token])

  return { quote, isLoading }
}
