import { useEffect, useState } from 'react'

import type { Quote } from '@/features/quotes/domain/quote'
import {
  createContractFromQuote,
  getContractableQuotes,
} from '@/features/contracts/services/contractService'

/** Accepted quotes that can become a contract, and the action to create one. */
export function useNewContract() {
  const [quotes, setQuotes] = useState<Quote[]>([])

  useEffect(() => {
    let cancelled = false
    void getContractableQuotes().then(({ data }) => {
      if (!cancelled) setQuotes(data ?? [])
    })
    return () => {
      cancelled = true
    }
  }, [])

  return { quotes, createFromQuote: createContractFromQuote }
}
